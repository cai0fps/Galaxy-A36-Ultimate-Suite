$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$distDir = Join-Path $root "dist"
New-Item -ItemType Directory -Force -Path $distDir | Out-Null
$zipPath = Join-Path $distDir "A36_Ultimate_Suite.zip"

$excludeNames = @("README.md", "README.pt-BR.md", "CHANGELOG.md", "update.json", "LICENSE", ".gitignore", "build.ps1")
$excludeDirs = @(".git", "dist")

# Normalize LF on text/script module files
$textFiles = @("module.prop", "hosts_clean", "customize.sh", "post-fs-data.sh", "boot-completed.sh", "service.sh", "apply_temp.sh", "webui_api.sh", "webroot\index.html")
foreach ($rel in $textFiles) {
  $p = Join-Path $root $rel
  if (Test-Path $p) {
    $raw = [System.IO.File]::ReadAllText($p, [System.Text.UTF8Encoding]::new($false))
    $lf = ($raw -replace "`r`n", "`n") -replace "`r", "`n"
    if (-not $lf.EndsWith("`n")) { $lf += "`n" }
    [System.IO.File]::WriteAllText($p, $lf, [System.Text.UTF8Encoding]::new($false))
  }
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

$fs = [System.IO.File]::Open($zipPath, [System.IO.FileMode]::Create)
$za = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)

Get-ChildItem -Path $root -Recurse -File | ForEach-Object {
  $relPath = $_.FullName.Substring($root.Length + 1).Replace('\', '/')
  $topDir = $relPath.Split('/')[0]
  if ($excludeDirs -contains $topDir) { return }
  if ($excludeNames -contains $relPath) { return }
  if ($relPath.EndsWith(".zip") -or $relPath.EndsWith(".tmp")) { return }
  [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, $_.FullName, $relPath, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
}

$za.Dispose()
$fs.Dispose()

$size = (Get-Item $zipPath).Length
Write-Output "[+] Build concluido: $zipPath ($size bytes)"
