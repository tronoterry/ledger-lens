<#
  get-apk.ps1 — pull the latest CI-built APK and copy it to OneDrive.
  Run from inside the repo folder, with the GitHub CLI (gh) authenticated.

  Examples:
    .\scripts\get-apk.ps1                 # latest run on the build-apk workflow
    .\scripts\get-apk.ps1 -RunId 123456   # a specific run
    .\scripts\get-apk.ps1 -Version v10    # custom OneDrive filename suffix
#>
param(
  [string]$RunId,
  [string]$Version,
  [string]$Workflow = "build-apk.yml"
)

$ErrorActionPreference = "Stop"

# 1. Resolve the run id (latest successful run if not supplied)
if (-not $RunId) {
  Write-Host "Finding latest run for $Workflow ..."
  $RunId = gh run list --workflow $Workflow -L 1 --json databaseId -q ".[0].databaseId"
  if (-not $RunId) { throw "No runs found for $Workflow. Push to main or run: gh workflow run $Workflow" }
}

# 2. Wait for it to finish (no-op if already done)
Write-Host "Watching run $RunId ..."
gh run watch $RunId --exit-status

# 3. Auto-version the OneDrive filename if not given (app-debug-vN.apk)
if (-not $Version) {
  $existing = Get-ChildItem "$env:OneDrive\app-debug-v*.apk" -ErrorAction SilentlyContinue |
              ForEach-Object { if ($_.BaseName -match 'v(\d+)$') { [int]$Matches[1] } }
  $next = if ($existing) { ([int]($existing | Measure-Object -Maximum).Maximum) + 1 } else { 1 }
  $Version = "v$next"
}

# 4. Download the artifact (matches the workflow's artifact name)
if (Test-Path _apk\app-debug.apk) { Remove-Item _apk\app-debug.apk -Force }
gh run download $RunId -n app-debug-apk -D _apk

# 5. Copy to OneDrive
$dest = "$env:OneDrive\app-debug-$Version.apk"
Copy-Item _apk\app-debug.apk $dest -Force
Write-Host "Copied to $dest" -ForegroundColor Green
