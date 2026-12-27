# All paths and application state here are synthetic. No real game or user folders.
$ErrorActionPreference='Stop'
. "$PSScriptRoot/../install.ps1"
$built = (Resolve-Path "$PSScriptRoot/../releases/unified/StatsButBetter.op").Path
$parent = (Resolve-Path "$PSScriptRoot/../releases").Path
$root = Join-Path $parent ('migration-test-'+[guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $root
$script:running = $false
function Get-Process([string]$Name,[string]$ErrorAction) {
    if ($Name -notin 'TrackmaniaTurbo','ManiaPlanet') { throw 'Incorrect game check' }
    if ($script:running) { return $Name }
}
function Assert-StatsTest($Condition,[string]$Label) { if (!$Condition) { throw $Label } }
function Expect-StatsFailure([scriptblock]$Action,[string]$Message) {
    try { & $Action } catch { if ($_.Exception.Message -match $Message) { return }; throw }
    throw "Expected rejection for $Message"
}
function New-Fixture([string]$Case) {
    $base = Join-Path $root $Case
    $null = New-Item -ItemType Directory -Path "$base/Plugins" -Force
    Set-Content -LiteralPath "$base/settings.ini" -Value 'synthetic settings' -NoNewline
    Set-Content -LiteralPath "$base/Plugins/Other.op" -Value 'unrelated' -NoNewline
    return $base
}
function New-OldPackage([string]$Path,[string]$Module,[string]$Version) {
    $zip=[IO.Compression.ZipFile]::Open($Path,[IO.Compression.ZipArchiveMode]::Create)
    try {
        $writer=[IO.StreamWriter]::new($zip.CreateEntry('info.toml').Open())
        try {
            $writer.WriteLine('[meta]')
            $writer.WriteLine('name = "StatsButBetter"')
            $writer.WriteLine('version = "'+$Version+'"')
            $writer.WriteLine('[script]')
            $writer.WriteLine('module = "'+$Module+'"')
        } finally { $writer.Dispose() }
    } finally { $zip.Dispose() }
}
function Confirm-StatsInstall($Base) {
    $active = @(Get-ChildItem -LiteralPath "$Base/Plugins" -Filter 'StatsButBetter*.op')
    Assert-StatsTest ($active.Count -eq 1 -and $active[0].Name -eq 'StatsButBetter.op') 'Duplicate or missing package'
    Assert-StatsTest ((Get-FileHash $active[0].FullName).Hash -eq (Get-FileHash $built).Hash) 'Bad package'
    Assert-StatsTest ((Get-Content "$Base/settings.ini") -eq 'synthetic settings') 'Changed settings'
    Assert-StatsTest ((Get-Content "$Base/Plugins/Other.op") -eq 'unrelated') 'Changed unrelated plugin'
}
try {
    foreach ($game in 'Turbo','TM2') {
        $base = New-Fixture $game
        $file = if ($game -eq 'Turbo') {'StatsButBetter-Turbo.op'} else {'StatsButBetter.op'}
        $legacy = "$base/Plugins/$file"
        if ($game -eq 'Turbo') { New-OldPackage $legacy StatsButBetterTurbo 1.1.0 }
        else { New-OldPackage $legacy StatsButBetter 1.4.0 }
        $before = (Get-FileHash $legacy).Hash
        $null = Install-StatsPackage $base $built $game
        $script:running = $true
        Expect-StatsFailure { Install-StatsPackage $base $built $game -Apply } 'Close the game'
        $script:running = $false
        Assert-StatsTest ((Get-FileHash $legacy).Hash -eq $before) 'Preview or busy game changed install'
        $null = Install-StatsPackage $base $built $game -Apply
        Confirm-StatsInstall $base
        $backup=Get-ChildItem -LiteralPath $base -Directory -Filter 'StatsButBetter-backup-*'
        Assert-StatsTest ((Get-FileHash "$($backup.FullName)/$file").Hash -eq $before) 'Missing backup'
        Assert-StatsTest ((Install-StatsPackage $base $built $game -Apply) -eq 'Already current') 'Idempotency'
    }
    # Verify the previously published pair when present locally.
    $previous = Join-Path $parent 'v1.4.0'
    if (Test-Path -LiteralPath "$previous/StatsButBetter-Turbo.op") {
        foreach ($game in 'TM2','Turbo') {
            $base = New-Fixture "Released-$game"
            $file = if ($game -eq 'Turbo') {'StatsButBetter-Turbo.op'} else {'StatsButBetter.op'}
            Copy-Item -LiteralPath "$previous/$file" -Destination "$base/Plugins/$file"
            $null = Install-StatsPackage $base $built $game -Apply
            Confirm-StatsInstall $base
            $backup = Get-ChildItem -LiteralPath $base -Directory -Filter 'StatsButBetter-backup-*'
            Assert-StatsTest ((Get-FileHash "$backup/$file").Hash -eq (Get-FileHash "$previous/$file").Hash) 'Backup changed'
            "PASS $game v1.4.0 release archive upgrade and byte-identical backup"
        }
    }
    $base=New-Fixture Fresh
    $null=Install-StatsPackage $base $built Turbo -Apply
    Confirm-StatsInstall $base
    New-OldPackage "$base/Plugins/StatsButBetterTurbo.op" StatsButBetterTurbo 1.0.0
    New-OldPackage "$base/Plugins/StatsButBetter-Turbo-local.op" StatsButBetterTurbo 1.1.0
    $null=Install-StatsPackage $base $built Turbo -Apply
    Confirm-StatsInstall $base
    $base=New-Fixture Source
    $null=New-Item -ItemType Directory -Path "$base/Plugins/StatsButBetterTurbo"
    Expect-StatsFailure { Install-StatsPackage $base $built Turbo -Apply } 'source installation'
    foreach($v in '1.5.0','2.0.0') {
        $base=New-Fixture "Blocked-$v"
        New-OldPackage "$base/Plugins/StatsButBetter.op" StatsButBetter $v
        Expect-StatsFailure { Install-StatsPackage $base $built TM2 -Apply } 'downgrade|different content'
    }
    $base=New-Fixture Unknown
    New-OldPackage "$base/Plugins/StatsButBetter-copy.op" StatsButBetterTurbo 1.1.0
    Expect-StatsFailure { Install-StatsPackage $base $built Turbo -Apply } 'Unrecognized'
    $base=New-Fixture Rollback
    $old="$base/Plugins/StatsButBetter-Turbo.op"
    New-OldPackage $old StatsButBetterTurbo 1.1.0
    $original=(Get-FileHash $old).Hash
    function Move-StatsArchive([string]$From,[string]$To) {
        if ([IO.Path]::GetFileName($From) -eq 'candidate.tmp') { throw 'Synthetic failure' }
        [IO.File]::Move($From,$To)
    }
    Expect-StatsFailure { Install-StatsPackage $base $built Turbo -Apply } 'Synthetic failure'
    Assert-StatsTest ((Get-FileHash $old).Hash -eq $original) 'Could not restore old archive'
    Assert-StatsTest (!(Test-Path "$base/Plugins/StatsButBetter.op")) 'Unexpected partial install'
    'PASS migration preview, running-game refusal, TM2/Turbo upgrades, backup, repeat, duplicates, blocked installs and rollback'
} finally {
    $resolved=(Resolve-Path -LiteralPath $root).Path
    if ((Split-Path $resolved -Parent) -eq $parent -and (Split-Path $resolved -Leaf) -match '^migration-test-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
