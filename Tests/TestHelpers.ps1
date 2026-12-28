function Add-SDTestFailure {
    param (
        [string]$TestName,
        [string]$Expected,
        [string]$Actual
    )

    $FailureStore = Get-Variable `
        -Name SDTestFailures `
        -Scope Global `
        -ErrorAction SilentlyContinue

    if ($null -ne $FailureStore) {
        $FailureStore.Value.Add(
            [PSCustomObject]@{
                TestName = $TestName
                Expected = $Expected
                Actual   = $Actual
            }
        )
    }
}

function Assert-SDTestResult {
    param (
        [string]$TestName,
        $ExpectedResult,
        $ActualResult
    )

    $Passed = [object]::Equals($ExpectedResult, $ActualResult)

    $ExpectedText = if ($null -eq $ExpectedResult) {
        "<null>"
    } else {
        [string]$ExpectedResult
    }

    $ActualText = if ($null -eq $ActualResult) {
        "<null>"
    } else {
        [string]$ActualResult
    }

    if ($Passed) {
        Write-Host "[PASS] " -ForegroundColor Green -NoNewline
    } else {
        Write-Host "[FAIL] " -ForegroundColor Red -NoNewline

        Add-SDTestFailure `
            -TestName $TestName `
            -Expected $ExpectedText `
            -Actual $ActualText
    }

    Write-Host "$TestName | Expected: $ExpectedText | Actual: $ActualText"

    return $Passed
}

function Compare-SDTestResults {
    param (
        [string]$TestName,
        [PSCustomObject]$ExpectedResult,
        [PSCustomObject]$ActualResult
    )

    Write-Host "`n[TEST] $TestName" -ForegroundColor Cyan

    $FailCount = 0
    $TotalCount = @($ExpectedResult.PSObject.Properties).Count

    foreach ($Property in $ExpectedResult.PSObject.Properties) {
        $ActualProperty = $ActualResult.PSObject.Properties[$Property.Name]

        if ($null -eq $ActualProperty) {
            Write-Host "[FAIL] Missing property: $($Property.Name)" `
                -ForegroundColor Red

            Add-SDTestFailure `
                -TestName "$TestName - $($Property.Name)" `
                -Expected "Property exists" `
                -Actual "Property missing"

            $FailCount++
            continue
        }

        $Passed = Assert-SDTestResult `
            -TestName "$TestName - $($Property.Name)" `
            -ExpectedResult $Property.Value `
            -ActualResult $ActualProperty.Value

        if (-not $Passed) {
            $FailCount++
        }
    }

    if ($FailCount -gt 0) {
        $PassedCount = $TotalCount - $FailCount

        throw "$TestName failed: $PassedCount/$TotalCount assertions passed."
    }

    Write-Host "All tests passed ($TotalCount/$TotalCount)" `
        -ForegroundColor Green
}