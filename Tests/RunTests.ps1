$ErrorActionPreference = "Stop"

$TestFiles = @(
    Get-ChildItem -LiteralPath $PSScriptRoot `
        -Filter "*.Tests.ps1" -File |
        Sort-Object Name
)

if ($TestFiles.Count -eq 0) {
    throw "No test suites found."
}

$PassedCount = 0
$FailedCount = 0

$SuiteResults = New-Object 'System.Collections.Generic.List[object]'

$TotalStopwatch = [System.Diagnostics.Stopwatch]::StartNew()

$PreviousFailureStore = Get-Variable `
    -Name SDTestFailures `
    -Scope Global `
    -ErrorAction SilentlyContinue

$HadPreviousFailureStore = $null -ne $PreviousFailureStore

$PreviousFailureValue = if ($HadPreviousFailureStore) {
    $PreviousFailureStore.Value
} else {
    $null
}

try {
    foreach ($TestFile in $TestFiles) {
        Write-Host "`n========================================"
        Write-Host $TestFile.Name -ForegroundColor Cyan
        Write-Host "========================================"

        $global:SDTestFailures = New-Object `
            'System.Collections.Generic.List[object]'

        $SuiteStopwatch = [System.Diagnostics.Stopwatch]::StartNew()

        $SuitePassed = $true
        $ExceptionMessage = $null
        $ExceptionLocation = $null
        $ExceptionStackTrace = $null

        try {
            & $TestFile.FullName
        }
        catch {
            $SuitePassed = $false

            $ExceptionMessage = $_.Exception.Message
            $ExceptionLocation = $_.InvocationInfo.PositionMessage
            $ExceptionStackTrace = $_.ScriptStackTrace
        }
        finally {
            $SuiteStopwatch.Stop()
        }

        $Failures = $global:SDTestFailures.ToArray()

        if ($Failures.Count -gt 0) {
            $SuitePassed = $false
        }

        $Duration = $SuiteStopwatch.Elapsed

        if ($SuitePassed) {
            $PassedCount++

            Write-Host "`n[SUITE PASSED] $($TestFile.Name)" `
                -ForegroundColor Green
        } else {
            $FailedCount++

            Write-Host "`n[SUITE FAILED] $($TestFile.Name)" `
                -ForegroundColor Red

            if ($ExceptionMessage) {
                Write-Host $ExceptionMessage -ForegroundColor Red
            }
        }

        Write-Host (
            "Duration: {0:N2} s" -f $Duration.TotalSeconds
        ) -ForegroundColor DarkGray

        $SuiteResults.Add(
            [PSCustomObject]@{
                Name                = $TestFile.Name
                Passed              = $SuitePassed
                Duration            = $Duration
                Failures            = $Failures
                ExceptionMessage    = $ExceptionMessage
                ExceptionLocation   = $ExceptionLocation
                ExceptionStackTrace = $ExceptionStackTrace
            }
        )
    }
}
finally {
    $TotalStopwatch.Stop()

    if ($HadPreviousFailureStore) {
        $global:SDTestFailures = $PreviousFailureValue
    } else {
        Remove-Variable `
            -Name SDTestFailures `
            -Scope Global `
            -ErrorAction SilentlyContinue
    }
}

# --------------------------------------------------
# Suite results
# --------------------------------------------------

Write-Host "`n========================================"
Write-Host "Support Diagnostic - Suite Results"
Write-Host "========================================"

foreach ($Suite in $SuiteResults) {
    if ($Suite.Passed) {
        Write-Host "[PASS] " -ForegroundColor Green -NoNewline
    } else {
        Write-Host "[FAIL] " -ForegroundColor Red -NoNewline
    }

    Write-Host (
        "{0,-40} {1,8:N2} s" -f `
            $Suite.Name,
            $Suite.Duration.TotalSeconds
    )
}

# --------------------------------------------------
# Failure details
# --------------------------------------------------

if ($FailedCount -gt 0) {
    Write-Host "`n========================================"
    Write-Host "Support Diagnostic - Failure Details" `
        -ForegroundColor Red
    Write-Host "========================================"

    $FailedSuites = @(
        $SuiteResults | Where-Object {
            -not $_.Passed
        }
    )

    foreach ($Suite in $FailedSuites) {
        Write-Host "`n$($Suite.Name)" -ForegroundColor Red
        Write-Host "----------------------------------------"

        if ($Suite.Failures.Count -gt 0) {
            Write-Host "Failed assertions: $($Suite.Failures.Count)"

            foreach ($Failure in $Suite.Failures) {
                Write-Host "`n[FAIL] $($Failure.TestName)" `
                    -ForegroundColor Red

                Write-Host "  Expected : $($Failure.Expected)"
                Write-Host "  Actual   : $($Failure.Actual)"
            }
        }

        if ($Suite.ExceptionMessage) {
            Write-Host "`nException:" -ForegroundColor Yellow
            Write-Host $Suite.ExceptionMessage

            if ($Suite.ExceptionLocation) {
                Write-Host "`nLocation:" -ForegroundColor Yellow
                Write-Host $Suite.ExceptionLocation
            }

            if ($Suite.ExceptionStackTrace) {
                Write-Host "`nStack trace:" -ForegroundColor Yellow
                Write-Host $Suite.ExceptionStackTrace
            }
        }
    }
}

# --------------------------------------------------
# Global summary
# --------------------------------------------------

$TotalFailedAssertions = 0

foreach ($Suite in $SuiteResults) {
    $TotalFailedAssertions += $Suite.Failures.Count
}

$SuccessRate = (
    $PassedCount / $TestFiles.Count
) * 100

$FailureColor = if ($FailedCount -gt 0) {
    "Red"
} else {
    "Green"
}

Write-Host "`n========================================"
Write-Host "Support Diagnostic - Test Summary"
Write-Host "========================================"

Write-Host "Total suites      : $($TestFiles.Count)"
Write-Host "Passed suites     : $PassedCount" -ForegroundColor Green
Write-Host "Failed suites     : $FailedCount" -ForegroundColor $FailureColor
Write-Host "Failed assertions : $TotalFailedAssertions" -ForegroundColor $FailureColor

Write-Host (
    "Success rate      : {0:N2}%" -f $SuccessRate
)

Write-Host (
    "Total duration    : {0:N2} s" -f `
        $TotalStopwatch.Elapsed.TotalSeconds
)

if ($FailedCount -gt 0) {
    Write-Host "`nTEST RUN FAILED" -ForegroundColor Red

    throw "$FailedCount test suite(s) failed."
}

Write-Host "`nAll test suites passed." -ForegroundColor Green