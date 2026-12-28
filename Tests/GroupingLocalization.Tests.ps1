. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Localization\Localization.ps1"
. "$PSScriptRoot\..\Output\Formatting.ps1"
. "$PSScriptRoot\..\Output\Grouping.ps1"

$French = Get-SDLocalization -Language "fr-FR"
$English = Get-SDLocalization -Language "en-US"

function New-TestSkippedResult {
    param (
        [string]$ID = "TEST_RULE",
        [string]$Target = "DEMO-ETHERNET",
        [string]$TargetKey,
        [string]$Message = "Interface inactive",
        [string]$MessageKey = "Rules.Network.Common.InactiveInterface",
        [object[]]$MessageArguments = @()
    )

    [PSCustomObject]@{
        ID = $ID
        Status = "Skipped"
        Target = $Target
        TargetKey = $TargetKey
        Message = $Message
        MessageKey = $MessageKey
        MessageArguments = $MessageArguments
    }
}

$Results = @(
    (New-TestSkippedResult -ID "TEST_APIPA")
    (New-TestSkippedResult -ID "TEST_GATEWAY")
    (New-TestSkippedResult -ID "TEST_ROUTE")
)

$OriginalJson = ConvertTo-Json -InputObject $Results -Depth 10 -Compress

$FrenchResult = @(Merge-SDSkippedResults -Results $Results -Localization $French)
$EnglishResult = @(Merge-SDSkippedResults -Results $Results -Localization $English)

$FrenchMessage = Get-SDAnalysisMessage -Result $Results[0] -Localization $French
$EnglishMessage = Get-SDAnalysisMessage -Result $Results[0] -Localization $English

$Cases = @(
    @{
        Name = "Grouping: Same target and message"
        Expected = 1
        Actual = $FrenchResult.Count
    }
    @{
        Name = "Grouping: Different rule IDs"
        Expected = 3
        Actual = $FrenchResult[0].Count
    }
    @{
        Name = "Grouping: Generated ID"
        Expected = "GROUPED_SKIPPED"
        Actual = $FrenchResult[0].ID
    }
    @{
        Name = "Grouping: Preserved status"
        Expected = "Skipped"
        Actual = $FrenchResult[0].Status
    }
    @{
        Name = "Grouping: Preserved raw target"
        Expected = "DEMO-ETHERNET"
        Actual = $FrenchResult[0].Target
    }
    @{
        Name = "Localization: French message"
        Expected = "$FrenchMessage (3 contrôles ignorés)"
        Actual = $FrenchResult[0].Message
    }
    @{
        Name = "Localization: English message"
        Expected = "$EnglishMessage (3 skipped checks)"
        Actual = $EnglishResult[0].Message
    }
    @{
        Name = "Localization: English group count"
        Expected = 3
        Actual = $EnglishResult[0].Count
    }
    @{
        Name = "Mutation: Original results unchanged"
        Expected = $OriginalJson
        Actual = (ConvertTo-Json -InputObject $Results -Depth 10 -Compress)
    }
)

# Different raw targets

$Results = @(
    (New-TestSkippedResult -Target "DEMO-ETHERNET")
    (New-TestSkippedResult -Target "DEMO-WIFI")
)

$Merged = @(Merge-SDSkippedResults -Results $Results -Localization $French)

$Cases += @{
    Name = "Grouping: Different raw targets"
    Expected = 2
    Actual = $Merged.Count
}

# Different message keys

$Results = @(
    (New-TestSkippedResult)
    (New-TestSkippedResult -MessageKey "Rules.Network.Gateway.NotRequired")
)

$Merged = @(Merge-SDSkippedResults -Results $Results -Localization $French)

$Cases += @{
    Name = "Grouping: Different message keys"
    Expected = 2
    Actual = $Merged.Count
}

# Identical message arguments

$Results = @(
    (New-TestSkippedResult -MessageArguments @("A", 10))
    (New-TestSkippedResult -MessageArguments @("A", 10))
)

$Merged = @(Merge-SDSkippedResults -Results $Results -Localization $French)

$Cases += @{
    Name = "Grouping: Identical message arguments"
    Expected = 1
    Actual = $Merged.Count
}

# Different message arguments

$Results = @(
    (New-TestSkippedResult -MessageArguments @("A", 10))
    (New-TestSkippedResult -MessageArguments @("A", 20))
)

$Merged = @(Merge-SDSkippedResults -Results $Results -Localization $French)

$Cases += @{
    Name = "Grouping: Different message arguments"
    Expected = 2
    Actual = $Merged.Count
}

# Different argument order

$Results = @(
    (New-TestSkippedResult -MessageArguments @("A", "B"))
    (New-TestSkippedResult -MessageArguments @("B", "A"))
)

$Merged = @(Merge-SDSkippedResults -Results $Results -Localization $French)

$Cases += @{
    Name = "Grouping: Different argument order"
    Expected = 2
    Actual = $Merged.Count
}

# Stable translation keys

$Results = @(
    (New-TestSkippedResult -Message "Interface inactive")
    (New-TestSkippedResult -Message "Inactive interface")
)

$Merged = @(Merge-SDSkippedResults -Results $Results -Localization $French)

$Cases += @{
    Name = "Grouping: Same key with different raw messages"
    Expected = 1
    Actual = $Merged.Count
}

# Localized target

$Results = @(
    (New-TestSkippedResult `
        -Target "Matériel" `
        -TargetKey "Rules.EventLogs.HardwareError.Target")

    (New-TestSkippedResult `
        -Target "Hardware" `
        -TargetKey "Rules.EventLogs.HardwareError.Target")
)

$MergedFrench = @(Merge-SDSkippedResults -Results $Results -Localization $French)
$MergedEnglish = @(Merge-SDSkippedResults -Results $Results -Localization $English)

$Cases += @(
    @{
        Name = "Grouping: Same target key"
        Expected = 1
        Actual = $MergedFrench.Count
    }
    @{
        Name = "Localization: French target"
        Expected = "Matériel"
        Actual = $MergedFrench[0].Target
    }
    @{
        Name = "Localization: English target"
        Expected = "Hardware"
        Actual = $MergedEnglish[0].Target
    }
)

# Legacy results without localization properties

$LegacyResults = @(
    [PSCustomObject]@{
        ID = "LEGACY_A"
        Status = "Skipped"
        Target = "DEMO-ETHERNET"
        Message = "Legacy message"
    }
    [PSCustomObject]@{
        ID = "LEGACY_B"
        Status = "Skipped"
        Target = "DEMO-ETHERNET"
        Message = "Legacy message"
    }
)

$MergedFrench = @(Merge-SDSkippedResults -Results $LegacyResults -Localization $French)
$MergedEnglish = @(Merge-SDSkippedResults -Results $LegacyResults -Localization $English)

$Cases += @(
    @{
        Name = "Legacy: Group count"
        Expected = 1
        Actual = $MergedFrench.Count
    }
    @{
        Name = "Legacy: Merged result count"
        Expected = 2
        Actual = $MergedFrench[0].Count
    }
    @{
        Name = "Legacy: French counter"
        Expected = "Legacy message (2 contrôles ignorés)"
        Actual = $MergedFrench[0].Message
    }
    @{
        Name = "Legacy: English counter"
        Expected = "Legacy message (2 skipped checks)"
        Actual = $MergedEnglish[0].Message
    }
)

# Different legacy messages

$LegacyResults[1].Message = "Another legacy message"

$Merged = @(Merge-SDSkippedResults -Results $LegacyResults -Localization $French)

$Cases += @{
    Name = "Legacy: Different raw messages"
    Expected = 2
    Actual = $Merged.Count
}

# Different legacy targets

$LegacyResults[1].Message = "Legacy message"
$LegacyResults[1].Target = "DEMO-WIFI"

$Merged = @(Merge-SDSkippedResults -Results $LegacyResults -Localization $French)

$Cases += @{
    Name = "Legacy: Different raw targets"
    Expected = 2
    Actual = $Merged.Count
}

# Single skipped result

$Results = @(
    (New-TestSkippedResult)
)

$MergedFrench = @(Merge-SDSkippedResults -Results $Results -Localization $French)
$MergedEnglish = @(Merge-SDSkippedResults -Results $Results -Localization $English)

$Cases += @(
    @{
        Name = "Localization: French singular"
        Expected = "$FrenchMessage (1 contrôle ignoré)"
        Actual = $MergedFrench[0].Message
    }
    @{
        Name = "Localization: English singular"
        Expected = "$EnglishMessage (1 skipped check)"
        Actual = $MergedEnglish[0].Message
    }
)

# Non-skipped results

$NormalResult = [PSCustomObject]@{
    ID = "TEST_NORMAL"
    Status = "OK"
    Target = "DEMO-ETHERNET"
    Message = "Normal result"
    Value = 10
    Unit = "%"
}

$NormalJson = ConvertTo-Json -InputObject $NormalResult -Depth 10 -Compress

$Results = @(
    $NormalResult
    (New-TestSkippedResult)
    (New-TestSkippedResult)
)

$Merged = @(Merge-SDSkippedResults -Results $Results -Localization $English)

$Preserved = $Merged | Where-Object { $_.ID -eq "TEST_NORMAL" }

$Cases += @(
    @{
        Name = "Grouping: Mixed result count"
        Expected = 2
        Actual = $Merged.Count
    }
    @{
        Name = "Grouping: Non-skipped result unchanged"
        Expected = $NormalJson
        Actual = (ConvertTo-Json -InputObject $Preserved -Depth 10 -Compress)
    }
    @{
        Name = "Grouping: Non-skipped object preserved"
        Expected = $true
        Actual = [object]::ReferenceEquals($NormalResult, $Preserved)
    }
)

# Empty results

$Merged = @(Merge-SDSkippedResults -Results @() -Localization $French)

$Cases += @{
    Name = "Grouping: Empty results"
    Expected = 0
    Actual = $Merged.Count
}

# Execute assertions

$PassedCount = 0

foreach ($Case in $Cases) {
    $Passed = Assert-SDTestResult `
        -TestName $Case.Name `
        -ExpectedResult $Case.Expected `
        -ActualResult $Case.Actual

    if ($Passed) {
        $PassedCount++
    }
}

$TotalCount = $Cases.Count

if ($PassedCount -ne $TotalCount) {
    throw "Grouping localization tests failed: $PassedCount/$TotalCount passed."
}

Write-Host ""
Write-Host "Grouping localization tests: $PassedCount/$TotalCount passed." -ForegroundColor Green