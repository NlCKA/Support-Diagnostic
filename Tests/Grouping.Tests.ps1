. "$PSScriptRoot\..\Output\Grouping.ps1"
. "$PSScriptRoot\TestHelpers.ps1"

function Get-SDGroupingTestMetrics {
    param (
        [array]$OriginalResults,
        [array]$MergedResults
    )
    $OkResult = @($MergedResults | Where-Object { $_.Status -eq "OK"}).Count
    $SkippedResults = @($MergedResults | Where-Object { $_.Status -eq "Skipped" })
    if ($SkippedResults.Count -gt 0) {
        $GroupedResult = $SkippedResults[0]    
    } else {
        $GroupedResult = $null
    }

    $GroupCount = if ($null -ne $GroupedResult) {
        $GroupedResult.Count
    } else {
        $null
    }

    $ActualResult = [PSCustomObject]@{
        Total = $MergedResults.Count
        Ok = $OkResult
        Skipped = $SkippedResults.Count
        GroupedCount = $GroupCount
        GroupedTarget = $GroupedResult.Target
        GroupedID = $GroupedResult.ID
        OriginalCount = $OriginalResults.Count
    }

    return $ActualResult    
}

$MockResults = @(
    [PSCustomObject]@{
        ID = "NETWORK_APIPA"
        Status = "OK"
        Target = "Wi-Fi"
        Message = "Adresse IPv4 non APIPA"
    }
    [PSCustomObject]@{
        ID = "NETWORK_GATEWAY"
        Status = "OK"
        Target = "Wi-Fi"
        Message = "Passerelle configurée"
    }
    [PSCustomObject]@{
        ID = "NETWORK_DEFAULT_ROUTE"
        Status = "OK"
        Target = "Wi-Fi"
        Message = "Route présente"
    }
    [PSCustomObject]@{
        ID = "NETWORK_APIPA"
        Status = "Skipped"
        Target = "Ethernet 1"
        Message = "Interface non active"
    }
    [PSCustomObject]@{
        ID = "NETWORK_GATEWAY"
        Status = "Skipped"
        Target = "Ethernet 1"
        Message = "Interface non active"
    }
    [PSCustomObject]@{
        ID = "NETWORK_DEFAULT_ROUTE"
        Status = "Skipped"
        Target = "Ethernet 1"
        Message = "Interface non active"
    }
)

$MockAllSkippedResults = @(
    [PSCustomObject]@{
        ID = "NETWORK_APIPA"
        Status = "Skipped"
        Target = "Ethernet 1"
        Message = "Interface non active"
    }
    [PSCustomObject]@{
        ID = "NETWORK_GATEWAY"
        Status = "Skipped"
        Target = "Ethernet 1"
        Message = "Interface non active"
    }
    [PSCustomObject]@{
        ID = "NETWORK_DEFAULT_ROUTE"
        Status = "Skipped"
        Target = "Ethernet 1"
        Message = "Interface non active"
    }
    [PSCustomObject]@{
        ID = "NETWORK_APIPA"
        Status = "Skipped"
        Target = "Ethernet 2"
        Message = "Interface non active"
    }
    [PSCustomObject]@{
        ID = "NETWORK_GATEWAY"
        Status = "Skipped"
        Target = "Ethernet 2"
        Message = "Interface non active"
    }
    [PSCustomObject]@{
        ID = "NETWORK_DEFAULT_ROUTE"
        Status = "Skipped"
        Target = "Ethernet 2"
        Message = "Interface non active"
    }
)

$MockNoSkippedResults = @(
    $MockResults | Where-Object { $_.Status -eq "OK" }
)

$ExpectedNoSkippedResult = [PSCustomObject]@{
    Total         = 3
    OK            = 3
    Skipped       = 0
    GroupedCount  = $null
    GroupedTarget = $null
    GroupedID     = $null
    OriginalCount = 3
}

$ExpectedAllSkippedResult = [PSCustomObject]@{
    Total          = 2
    OK             = 0
    Skipped        = 2
    GroupedCount   = 3
    GroupedTarget  = "Ethernet 1"
    GroupedID      = "GROUPED_SKIPPED"
    OriginalCount  = 6
}

$MergedNoSkippedResults = @(
    Merge-SDSkippedResults -Results $MockNoSkippedResults
)

$MergedAllSkippedResults = @(
    Merge-SDSkippedResults -Results $MockAllSkippedResults
)

$MergedResults = @(Merge-SDSkippedResults -Results $MockResults)
# $OkResult = @($MergedResults | Where-Object { $_.Status -eq "OK"}).Count
# $SkippedResults = @($MergedResults | Where-Object { $_.Status -eq "Skipped" })
# $ActualResult = [PSCustomObject]@{
#     Total = $MergedResults.Count
#     Ok = $OkResult
#     Skipped = $SkippedResults.Count
#     GroupedCount = $SkippedResults[0].Count
#     GroupedTarget = $SkippedResults[0].Target
#     GroupedID = $SkippedResults[0].ID
#     OriginalCount = $MockResults.Count
# }

# Test 1
$ActualResult = Get-SDGroupingTestMetrics `
    -OriginalResults $MockNoSkippedResults `
    -MergedResults $MergedNoSkippedResults

# Test 2
$ActualResult2 = Get-SDGroupingTestMetrics `
    -OriginalResults $MockAllSkippedResults `
    -MergedResults $MergedAllSkippedResults `

# Test 1
# Compare-SDTestResults -TestName "No skipped results" -ExpectedResult $ExpectedNoSkippedResult -ActualResult $ActualResult

#Test 2
Compare-SDTestResults -TestName "All skipped results" -ExpectedResult $ExpectedAllSkippedResult -ActualResult $ActualResult2