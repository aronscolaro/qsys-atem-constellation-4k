param([string]$PluginDirectory = "")

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$artifactName = "ATEM 1ME Constellation 4K Control Suite.qplug"

if ([string]::IsNullOrWhiteSpace($PluginDirectory)) {
  $documents = [Environment]::GetFolderPath("MyDocuments")
  $PluginDirectory = Join-Path $documents "QSC\Q-Sys Designer\Plugins"
}

function Invoke-CheckedCommand {
  param([Parameter(Mandatory = $true)][string]$Label, [Parameter(Mandatory = $true)][scriptblock]$Command)
  & $Command
  if ($LASTEXITCODE -ne 0) { throw "$Label failed with exit code $LASTEXITCODE" }
}

Push-Location $root
try {
  if (-not (Get-Command npm -ErrorAction SilentlyContinue)) { throw "npm was not found in PATH. Install Node.js 20 or newer." }
  Invoke-CheckedCommand "Project checks" { npm run check }
  $source = Join-Path $root (Join-Path "dist" $artifactName)
  if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Build artifact was not produced: $source" }

  New-Item -ItemType Directory -Path $PluginDirectory -Force | Out-Null
  $target = Join-Path $PluginDirectory $artifactName
  $temporary = "$target.installing"
  try {
    Copy-Item -LiteralPath $source -Destination $temporary -Force
    $sourceHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
    $temporaryHash = (Get-FileHash -LiteralPath $temporary -Algorithm SHA256).Hash
    if ($sourceHash -ne $temporaryHash) { throw "Staged plugin hash does not match the build artifact." }
    Move-Item -LiteralPath $temporary -Destination $target -Force
  } finally {
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force }
  }

  $targetHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
  if ($sourceHash -ne $targetHash) { throw "Installed plugin hash does not match the build artifact." }
  Write-Host "Installed: $target"
  Write-Host "SHA-256: $targetHash"
  if (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match "Q-SYS|QSys" }) { Write-Warning "Q-SYS Designer is running. Restart it before loading the plugin." }
} finally {
  Pop-Location
}

