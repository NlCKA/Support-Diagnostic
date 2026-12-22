$ErrorActionPreference = "Stop"

$TestFiles = @(
    Get-ChildItem -LiteralPath $PSScriptRoot `
        -Filter "*.Tests.ps1" -File |
        Sort-Object Name
)

$PassedCount = 0
$FailedCount = 0

if ($TestFiles.Count -eq 0) {
    throw "No test suites found."
}

foreach ($TestFile in $TestFiles) {
    Write-Host "`n========================================"
    Write-Host $TestFile.Name -ForegroundColor Cyan
    Write-Host "========================================"

    try {
        & $TestFile.FullName

        $PassedCount++
    } catch {
        $FailedCount++

        Write-Host "[SUITE FAILED] $($TestFile.Name)" `
            -ForegroundColor Red

        Write-Host $_.Exception.Message -ForegroundColor Red
    }
}

Write-Host "`n========================================"
Write-Host "Support Diagnostic - Test Summary"
Write-Host "========================================"

Write-Host "Total suites : $($TestFiles.Count)"
Write-Host "Passed       : $PassedCount" -ForegroundColor Green
Write-Host "Failed       : $FailedCount" -ForegroundColor Red

if ($FailedCount -gt 0) {
    throw "$FailedCount test suite(s) failed."
}

Write-Host "`nAll test suites passed." -ForegroundColor Green