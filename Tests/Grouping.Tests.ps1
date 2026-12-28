$ErrorActionPreference = "Stop"

. "$PSScriptRoot\..\Output\Formatting.ps1"
. "$PSScriptRoot\..\Output\Grouping.ps1"
. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Localization\Localization.ps1"
. "$PSScriptRoot\..\Output\Formatting.ps1"

function New-SDMockNetworkResults {
    param (
        [string]$Target,
        [string]$Status
    )

    foreach ($ID in @(
        "NETWORK_APIPA",
        "NETWORK_GATEWAY",
        "NETWORK_DEFAULT_ROUTE"
    )) {
        [PSCustomObject]@{
            ID      = $ID
            Status  = $Status
            Target  = $Target
            Message = if ($Status -eq "Skipped") {
                "Interface non active"
            } else {
                "Contrôle effectué"
            }
        }
    }
}

function Get-SDGroupingTestMetrics {
    param (
        [array]$OriginalResults,
        [array]$MergedResults
    )

    $SkippedResults = @(
        $MergedResults | Where-Object {
            $_.Status -eq "Skipped"
        }
    )

    $GroupedResult = $SkippedResults | Select-Object -First 1

    return [PSCustomObject]@{
        Total          = $MergedResults.Count
        OK             = @($MergedResults | Where-Object {
            $_.Status -eq "OK"
        }).Count
        Skipped        = $SkippedResults.Count
        GroupedCount   = $GroupedResult.Count
        GroupedTarget  = $GroupedResult.Target
        GroupedID      = $GroupedResult.ID
        GroupedMessage = $GroupedResult.Message
        OriginalCount  = $OriginalResults.Count
    }
}

# Test 1: No skipped results

$MockResults = @(
    New-SDMockNetworkResults -Target "Demo Wi-Fi" -Status "OK"
)

$MergedResults = @(
    Merge-SDSkippedResults -Results $MockResults
)

$ExpectedResult = [PSCustomObject]@{
    Total          = 3
    OK             = 3
    Skipped        = 0
    GroupedTarget  = $null
    GroupedID      = $null
    GroupedMessage = $null
    OriginalCount  = 3
}

$ActualResult = Get-SDGroupingTestMetrics `
    -OriginalResults $MockResults `
    -MergedResults $MergedResults

Compare-SDTestResults `
    -TestName "No skipped results" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 2: All skipped results

$MockResults = @(
    New-SDMockNetworkResults -Target "Demo Ethernet 1" -Status "Skipped"
    New-SDMockNetworkResults -Target "Demo Ethernet 2" -Status "Skipped"
)

$MergedResults = @(
    Merge-SDSkippedResults -Results $MockResults
)

$ExpectedResult = [PSCustomObject]@{
    Total          = 2
    OK             = 0
    Skipped        = 2
    GroupedCount   = 3
    GroupedTarget  = "Demo Ethernet 1"
    GroupedID      = "GROUPED_SKIPPED"
    GroupedMessage = "Interface non active (3 contrôles ignorés)"
    OriginalCount  = 6
}

$ActualResult = Get-SDGroupingTestMetrics `
    -OriginalResults $MockResults `
    -MergedResults $MergedResults

Compare-SDTestResults `
    -TestName "All skipped results" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 3: Mixed results

$MockResults = @(
    New-SDMockNetworkResults -Target "Demo Wi-Fi" -Status "OK"
    New-SDMockNetworkResults -Target "Demo Ethernet 1" -Status "Skipped"
)

$MergedResults = @(
    Merge-SDSkippedResults -Results $MockResults
)

$ExpectedResult = [PSCustomObject]@{
    Total          = 4
    OK             = 3
    Skipped        = 1
    GroupedCount   = 3
    GroupedTarget  = "Demo Ethernet 1"
    GroupedID      = "GROUPED_SKIPPED"
    GroupedMessage = "Interface non active (3 contrôles ignorés)"
    OriginalCount  = 6
}

$ActualResult = Get-SDGroupingTestMetrics `
    -OriginalResults $MockResults `
    -MergedResults $MergedResults

Compare-SDTestResults `
    -TestName "Mixed diagnostic results" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 4: Independent groups

$MockResults = @(
    New-SDMockNetworkResults -Target "Demo Ethernet 1" -Status "Skipped"
    New-SDMockNetworkResults -Target "Demo Ethernet 2" -Status "Skipped"
)

$MergedResults = @(
    Merge-SDSkippedResults -Results $MockResults
)

$Group1 = $MergedResults | Where-Object {
    $_.Target -eq "Demo Ethernet 1"
}

$Group2 = $MergedResults | Where-Object {
    $_.Target -eq "Demo Ethernet 2"
}

$ExpectedResult = [PSCustomObject]@{
    Group1Count = 3
    Group2Count = 3
    TotalGroups = 2
}

$ActualResult = [PSCustomObject]@{
    Group1Count = $Group1.Count
    Group2Count = $Group2.Count
    TotalGroups = $MergedResults.Count
}

Compare-SDTestResults `
    -TestName "Independent interface groups" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult

Write-Host "`nGrouping test suite passed." -ForegroundColor Green