# Run from the checkout with PowerShell 7. Preview by default.
[CmdletBinding()]
param(
    [ValidateSet('Turbo','TM2')][string]$Game,
    [string]$Package = (Join-Path $PSScriptRoot 'releases/unified/StatsButBetter.op'),
    [switch]$Apply
)

function Read-StatsManifest([string]$Path) {
    $zip = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $entries = @($zip.Entries | Where-Object { $_.FullName -eq 'info.toml' })
        if ($entries.Count -ne 1 -or $entries[0].Length -gt 8192) { throw 'Unexpected manifest' }
        $reader = [IO.StreamReader]::new($entries[0].Open())
        try { $text = $reader.ReadToEnd() } finally { $reader.Dispose() }
        if ($text -cnotmatch '(?m)^name\s*=\s*"StatsButBetter"\s*$' -or
            $text -cnotmatch '(?m)^module\s*=\s*"StatsButBetter(?:Turbo)?"\s*$' -or
            $text -cnotmatch '(?m)^version\s*=\s*"(\d+\.\d+\.\d+)"\s*$') {
            throw 'Unrecognized StatsButBetter archive. Inspect it manually.'
        }
        return [version]$Matches[1]
    } finally { $zip.Dispose() }
}

function Move-StatsArchive([string]$From, [string]$To) {
    # File.Move never replaces an existing file.
    [IO.File]::Move($From, $To)
}

function Install-StatsPackage([string]$Root, [string]$Archive, [string]$Target, [switch]$Apply) {
    $ErrorActionPreference = 'Stop'
    $plugins = Join-Path $Root 'Plugins'
    foreach ($folder in $Root,$plugins) {
        $info = Get-Item -LiteralPath $folder -Force
        if (!$info.PSIsContainer -or ($info.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'Expected a regular Openplanet directory.'
        }
    }
    $process = switch ($Target) {
        'Turbo' { 'TrackmaniaTurbo' }
        'TM2' { 'ManiaPlanet' }
        default { throw 'Select Turbo or TM2.' }
    }
    $canonical = 'StatsButBetter.op'
    $destination = Join-Path $plugins $canonical
    $known = @($canonical,'StatsButBetter-Turbo.op','StatsButBetterTurbo.op','StatsButBetter-Turbo-local.op')
    $version = Read-StatsManifest $Archive
    if ($version -ne [version]'1.5.0') { throw 'Use the matching unified build.' }
    $zip = [IO.Compression.ZipFile]::OpenRead($Archive)
    try {
        $expected = @('info.toml','Main.as','TM2Main.as','TM2History.as','TM2Profile.as','TurboMain.as','TurboWindow.as')
        if ($zip.Entries.Count -ne $expected.Count -or (Compare-Object $expected @($zip.Entries.FullName) -CaseSensitive)) {
            throw 'Expected the unified package layout.'
        }
    } finally { $zip.Dispose() }
    $digest = (Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash
    $old = @()
    foreach ($item in Get-ChildItem -LiteralPath $plugins -Force -Filter 'StatsButBetter*') {
        if ($item.PSIsContainer -or $item.Extension -eq '.as') {
            throw 'Move the source installation outside Plugins manually before migrating.'
        }
        if ($item.Extension -ne '.op') { continue }
        if ($item.Name -notin $known -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'Unrecognized or linked plugin. Resolve the duplicate manually.'
        }
        $installed = Read-StatsManifest $item.FullName
        if ($installed -gt $version) { throw 'Refusing a downgrade.' }
        if ($item.Name -eq $canonical) {
            if ((Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash -eq $digest) { continue }
            if ($installed -eq $version) { throw 'Same version with different content. Inspect manually.' }
        }
        $old += $item
    }
    $install = !(Test-Path -LiteralPath $destination) -or ($old.Name -contains $canonical)
    if (!$install -and !$old.Count) { return 'Already current' }
    if (!$Apply) { return "Preview $Target. Back up $($old.Count) old package(s). Install unified file = $install" }
    if (Get-Process -Name $process -ErrorAction SilentlyContinue) { throw 'Close the game before applying.' }
    $backup = Join-Path $Root ('StatsButBetter-backup-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $backup
    $stage = Join-Path $backup 'candidate.tmp'
    if ($install) {
        [IO.File]::Copy($Archive,$stage)
        if ((Get-FileHash -LiteralPath $stage -Algorithm SHA256).Hash -ne $digest) { throw 'Staging failed' }
    }
    $moved = @()
    try {
        foreach ($item in $old) {
            Move-StatsArchive $item.FullName (Join-Path $backup $item.Name)
            $moved += $item
        }
        if ($install) { Move-StatsArchive $stage $destination }
    } catch {
        foreach ($item in $moved) {
            Move-StatsArchive (Join-Path $backup $item.Name) $item.FullName
        }
        throw
    }
    return "Installed $Target. Previous package(s) in $(Split-Path $backup -Leaf) outside Plugins."
}

if ($MyInvocation.InvocationName -ne '.') {
    if (!$Game) { throw 'Specify -Game Turbo or -Game TM2.' }
    $folder = if ($Game -eq 'Turbo') { 'OpenplanetTurbo' } else { 'Openplanet4' }
    Install-StatsPackage (Join-Path $HOME $folder) $Package $Game -Apply:$Apply
}
