param(
    [string]$Maven
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

if (-not $Maven) {
    $candidates = @(
        (Join-Path $projectRoot '.tools\apache-maven-3.10.0\bin\mvn.cmd'),
        (Join-Path (Split-Path -Parent $projectRoot) '.tools\apache-maven-3.10.0\bin\mvn.cmd'),
        'E:\Maven_3.10.0\apache-maven-3.10.0\bin\mvn.cmd'
    )
    $Maven = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $Maven) {
        $command = Get-Command mvn -ErrorAction SilentlyContinue
        if ($command) {
            $Maven = $command.Source
        }
        else {
            throw 'Maven не найден. Укажите путь: .\scripts\verify-variant3.ps1 -Maven C:\path\to\mvn.cmd'
        }
    }
}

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
