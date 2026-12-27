# Usage: pwsh -File build.ps1
# Builds local archives only. Run node tests/packages.cjs to check the result.
[CmdletBinding()]
param([string]$OutputDirectory = (Join-Path $PSScriptRoot 'releases/local-check'))

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
$folder = [System.IO.Directory]::CreateDirectory($OutputDirectory).FullName
$utf8 = [System.Text.UTF8Encoding]::new($false, $true)

function New-StatsPackage([string]$Game, [string]$Name, [string[]]$Files) {
    $source = Join-Path $PSScriptRoot $Game
    $destination = Join-Path $folder $Name
    $output = [System.IO.MemoryStream]::new()
    try {
        $zip = [System.IO.Compression.ZipArchive]::new(
            $output, [System.IO.Compression.ZipArchiveMode]::Create, $true)
        try {
            foreach ($file in $Files) {
                # Match Git's LF text and keep ZIP metadata independent of checkout time.
                $text = [System.IO.File]::ReadAllText((Join-Path $source $file), $utf8)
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
}

New-StatsPackage 'TM2' 'StatsButBetter.op' @('info.toml','Main.as','History.as','Profile.as')
New-StatsPackage 'Turbo' 'StatsButBetter-Turbo.op' @('info.toml','Main.as','Window.as')
