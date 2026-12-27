# Usage: pwsh -File build.ps1
# Builds local archives only. Run node tests/packages.cjs to check the result.
[CmdletBinding()]
param([string]$OutputDirectory = (Join-Path $PSScriptRoot 'releases/unified'))

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
$folder = [System.IO.Directory]::CreateDirectory($OutputDirectory).FullName
$utf8 = [System.Text.UTF8Encoding]::new($false, $true)

# Map source paths to unique root names for both Openplanet loaders.
$files = [ordered]@{
    'info.toml' = 'info.toml'
    'Main.as' = 'Main.as'
    'TM2Main.as' = 'TM2/Main.as'
    'TM2History.as' = 'TM2/History.as'
    'TM2Profile.as' = 'TM2/Profile.as'
    'TurboMain.as' = 'Turbo/Main.as'
    'TurboWindow.as' = 'Turbo/Window.as'
}
$destination = Join-Path $folder 'StatsButBetter.op'
if (Test-Path -LiteralPath (Join-Path $folder 'StatsButBetter-Turbo.op')) {
    throw 'Choose a clean output directory to avoid mixing old Turbo packages with this build.'
}
$output = [System.IO.MemoryStream]::new()
try {
    $zip = [System.IO.Compression.ZipArchive]::new(
        $output, [System.IO.Compression.ZipArchiveMode]::Create, $true)
    try {
        foreach ($file in $files.Keys) {
            # Match Git's LF text and keep ZIP metadata independent of checkout time.
            $text = [System.IO.File]::ReadAllText((Join-Path $PSScriptRoot $files[$file]), $utf8)
            $bytes = $utf8.GetBytes($text.Replace("`r`n", "`n"))
            $entry = $zip.CreateEntry($file, [System.IO.Compression.CompressionLevel]::NoCompression)
            $entry.LastWriteTime = [DateTimeOffset]::new(2000,1,1,0,0,0,[TimeSpan]::Zero)
            $entry.ExternalAttributes = 0
            $stream = $entry.Open()
            try { $stream.Write($bytes, 0, $bytes.Length) }
            finally { $stream.Dispose() }
        }
    } finally { $zip.Dispose() }
    [System.IO.File]::WriteAllBytes($destination, $output.ToArray())
} finally { $output.Dispose() }
Get-FileHash -Algorithm SHA256 -LiteralPath $destination
