. "$PSScriptRoot\..\Output\Grouping.ps1"
. "$PSScriptRoot\TestHelpers.ps1"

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

$ExpectedResult = [PSCustomObject]@{
    Total         = 4
    OK            = 3
    Skipped       = 1
    GroupedCount  = 3
    GroupedTarget = "Ethernet 1"
    GroupedID     = "GROUPED_SKIPPED"
    OriginalCount = 6
}

$MergedResults = Merge-SDSkippedResults -Results $MockResults
$ActualResult = [PSCustomObject]@{
    Total = @($MergedResults).Count
}

# $MergedResults

foreach ($Result in $MergedResults) {
    # $Result
    Compare-SDTestResults -TestName "Mixed grouping results" -ExpectedResult $ExpectedResult -ActualResult $Result
}