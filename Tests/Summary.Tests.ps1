$ErrorActionPreference = "Stop"

. "$PSScriptRoot\..\Core\Summary.ps1"
. "$PSScriptRoot\TestHelpers.ps1"

# Test 1: Mixed diagnostic results

$MockAnalysis = [PSCustomObject]@{
    Memory = @(
        [PSCustomObject]@{ Status = "Warning" }
    )
    Storage = @(
        [PSCustomObject]@{ Status = "OK" }
        [PSCustomObject]@{ Status = "OK" }
        [PSCustomObject]@{ Status = "Error" }
    )
    Network = @(
        [PSCustomObject]@{ Status = "OK" }
        [PSCustomObject]@{ Status = "OK" }
        [PSCustomObject]@{ Status = "OK" }
        [PSCustomObject]@{ Status = "Skipped" }
    )
    Services = @()
    Event = @()
    Connectivity = @()
}

$ExpectedResult = [PSCustomObject]@{
    Total   = 8
    OK      = 5
    Warning = 1
    Error   = 1
    Unknown = 0
    Skipped = 1
    Info    = 0
}

$ActualResult = Get-SDDiagnosticSummary -Analysis $MockAnalysis

Compare-SDTestResults `
    -TestName "Mixed diagnostic results" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 2: All supported statuses

$MockAnalysis = [PSCustomObject]@{
    Memory = @(
        [PSCustomObject]@{ Status = "OK" }
    )
    Storage = @(
        [PSCustomObject]@{ Status = "Warning" }
    )
    Network = @(
        [PSCustomObject]@{ Status = "Skipped" }
    )
    Services = @(
        [PSCustomObject]@{ Status = "Unknown" }
    )
    Event = @(
        [PSCustomObject]@{ Status = "Error" }
    )
    Connectivity = @(
        [PSCustomObject]@{ Status = "Info" }
    )
}

$ExpectedResult = [PSCustomObject]@{
    Total   = 6
    OK      = 1
    Warning = 1
    Error   = 1
    Unknown = 1
    Skipped = 1
    Info    = 1
}

$ActualResult = Get-SDDiagnosticSummary -Analysis $MockAnalysis

Compare-SDTestResults `
    -TestName "All supported statuses" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 3: All results OK

$MockAnalysis = [PSCustomObject]@{
    Memory = @(
        [PSCustomObject]@{ Status = "OK" }
    )
    Storage = @(
        [PSCustomObject]@{ Status = "OK" }
        [PSCustomObject]@{ Status = "OK" }
    )
    Network = @()
    Services = @()
    Event = @()
    Connectivity = @()
}

$ExpectedResult = [PSCustomObject]@{
    Total   = 3
    OK      = 3
    Warning = 0
    Error   = 0
    Unknown = 0
    Skipped = 0
    Info    = 0
}

$ActualResult = Get-SDDiagnosticSummary -Analysis $MockAnalysis

Compare-SDTestResults `
    -TestName "All results OK" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 4: Empty diagnostic

$MockAnalysis = [PSCustomObject]@{
    Memory       = @()
    Storage      = @()
    Network      = @()
    Services     = @()
    Event        = @()
    Connectivity = @()
}

$ExpectedResult = [PSCustomObject]@{
    Total   = 0
    OK      = 0
    Warning = 0
    Error   = 0
    Unknown = 0
    Skipped = 0
    Info    = 0
}

$ActualResult = Get-SDDiagnosticSummary -Analysis $MockAnalysis

Compare-SDTestResults `
    -TestName "Empty diagnostic" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult

Write-Host "`nSummary test suite passed." -ForegroundColor Green