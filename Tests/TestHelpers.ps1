function Assert-SDTestResult {
    param (
        $TestName,
        $ExpectedResult,
        $ActualResult
    )

    if ($ExpectedResult -ne $ActualResult) {
        $Failed = $true
        Write-Host "[FAIL] " -ForegroundColor Red -NoNewline
    } else {
        $Failed = $false
        Write-Host "[PASS] " -ForegroundColor Green -NoNewline
    }
    Write-Host "$TestName`t| Expected: $ExpectedResult | Actual: $ActualResult"

    return $Failed
}

function Compare-SDTestResults {
    param (
        $TestName,
        $ExpectedResult,
        $ActualResult
    )
    Write-Host "[TEST] $TestName"
    $FailCount = 0
    foreach ($Result in $ExpectedResult.PSObject.Properties) {
        $Property = $Result.Name
        $ExpectedValue = $Result.Value
        $ActualSummary = $ActualResult."$Property"    
        
        $AssertionResult = Assert-SDTestResult -TestName $Property -ExpectedResult $ExpectedValue -ActualResult $ActualSummary
        if ($AssertionResult) {
            $FailCount += 1
        }
    }

    $TotalCount = @($ExpectedResult.PSObject.Properties).Count

    if ($FailCount -eq 0) {
        Write-Host "All tests passed ($TotalCount/$TotalCount)" -ForegroundColor Green
        return $true
    } else {
        $PassedCount = $TotalCount - $FailCount
        Write-Host "$PassedCount/$TotalCount assertions passed - $FailCount failed" -ForegroundColor Red
        return $false
    }
}