param(
    [string]$Maven = 'mvn'
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $projectRoot
try {
    Write-Host '=== Unit tests (Surefire only) ==='
    & $Maven -B -ntp clean test -DskipITs=true
    if ($LASTEXITCODE -ne 0) {
        throw "Unit tests failed with exit code $LASTEXITCODE"
    }

    Write-Host '=== Integration tests (Failsafe only, unit tests skipped) ==='
    & $Maven -B -ntp verify -DskipUTs=true -DskipITs=false
    if ($LASTEXITCODE -ne 0) {
        throw "Integration tests failed with exit code $LASTEXITCODE"
    }

    Write-Host '=== Reports and JAR ==='
    Get-ChildItem -Path 'target/surefire-reports/TEST-*.xml' -ErrorAction SilentlyContinue |
        Select-Object Name, Length
    Get-ChildItem -Path 'target/failsafe-reports/TEST-*.xml' -ErrorAction SilentlyContinue |
        Select-Object Name, Length
    Get-ChildItem -Path 'target/task-manager-cicd-1.0.0.jar' -ErrorAction SilentlyContinue |
        Select-Object Name, Length
    Write-Host 'Variant 3 verification completed successfully.'
}
finally {
    Pop-Location
}
