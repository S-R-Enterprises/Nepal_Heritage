<#
  Verification script for the Hidden Gems camera/GPS/offline-sync feature.
  Run AFTER both implementation agents have finished and reported.

  From the repository root:
    powershell -ExecutionPolicy Bypass -File tools\verify_hidden_gems.ps1
#>

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot

function Invoke-Step {
    param(
        [string] $Title,
        [string] $WorkingDirectory,
        [string[]] $Command
    )
    Write-Host "`n=== $Title ===" -ForegroundColor Cyan
    Push-Location $WorkingDirectory
    try {
        & $Command[0] @($Command[1..($Command.Count - 1)])
        if ($LASTEXITCODE -ne 0) {
            Write-Host "FAILED: $Title (exit $LASTEXITCODE)" -ForegroundColor Red
            $script:failures++
        } else {
            Write-Host "OK: $Title" -ForegroundColor Green
        }
    } finally {
        Pop-Location
    }
}

$script:failures = 0

Invoke-Step 'Generate Drift code' $root @('dart', 'run', 'build_runner', 'build', '--delete-conflicting-outputs')
Invoke-Step 'Flutter analyze' $root @('flutter', 'analyze')
Invoke-Step 'Flutter tests' $root @('flutter', 'test')
Invoke-Step 'Debug APK build' $root @('flutter', 'build', 'apk', '--debug')

Invoke-Step 'API typecheck' "$root\server" @('npm', 'run', 'typecheck')
Invoke-Step 'API tests' "$root\server" @('npm', 'test')

Write-Host "`n=== Summary ===" -ForegroundColor Cyan
if ($script:failures -eq 0) {
    Write-Host 'All verification steps passed.' -ForegroundColor Green
} else {
    Write-Host "$($script:failures) verification step(s) failed." -ForegroundColor Red
    exit 1
}
