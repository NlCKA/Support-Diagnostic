$ErrorActionPreference = "Stop"

. "$PSScriptRoot\..\Output\Formatting.ps1"
. "$PSScriptRoot\..\Localization\Localization.ps1"
. "$PSScriptRoot\TestHelpers.ps1"

# Test 1: Storage sizes

$ExpectedResult = [PSCustomObject]@{
    Integer = "16 GiB"
    Decimal = "15,25 GiB"
    Zero    = "0 GiB"
    Missing = "—"
}

$ActualResult = [PSCustomObject]@{
    Integer = Format-SDSize -Value 16
    Decimal = Format-SDSize -Value 15.25
    Zero    = Format-SDSize -Value 0
    Missing = Format-SDSize -Value $null
}

Compare-SDTestResults `
    -TestName "Storage size formatting" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 2: Percentages

$ExpectedResult = [PSCustomObject]@{
    Integer   = "75 %"
    Decimal   = "81,25 %"
    Zero      = "0 %"
    Maximum   = "100 %"
    Precision = "0,99 %"
    Missing   = "—"
}

$ActualResult = [PSCustomObject]@{
    Integer   = Format-SDPercentage -Value 75
    Decimal   = Format-SDPercentage -Value 81.25
    Zero      = Format-SDPercentage -Value 0
    Maximum   = Format-SDPercentage -Value 100
    Precision = Format-SDPercentage -Value 0.989999999999995
    Missing   = Format-SDPercentage -Value $null
}

Compare-SDTestResults `
    -TestName "Percentage formatting" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 3: Latency

$ExpectedResult = [PSCustomObject]@{
    Integer = "25 ms"
    Decimal = "6,5 ms"
    Zero    = "0 ms"
    Missing = "—"
}

$ActualResult = [PSCustomObject]@{
    Integer = Format-SDLatency -Value 25
    Decimal = Format-SDLatency -Value 6.5
    Zero    = Format-SDLatency -Value 0
    Missing = Format-SDLatency -Value $null
}

Compare-SDTestResults `
    -TestName "Latency formatting" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 4: Dates

$MockDate = [datetime]::new(2026, 1, 15, 14, 30, 45)

$ExpectedResult = [PSCustomObject]@{
    Standard    = "15/01/2026 14:30"
    WithSeconds = "15/01/2026 14:30:45"
    Missing     = "—"
}

$ActualResult = [PSCustomObject]@{
    Standard    = Format-SDDateTime -Value $MockDate
    WithSeconds = Format-SDDateTime -Value $MockDate -IncludeSeconds
    Missing     = Format-SDDateTime -Value $null
}

Compare-SDTestResults `
    -TestName "Date formatting" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 5: Singular and plural

$ExpectedResult = [PSCustomObject]@{
    Zero     = "0 contrôle"
    Singular = "1 contrôle"
    Plural   = "5 contrôles"
    Missing  = "—"
}

$ActualResult = [PSCustomObject]@{
    Zero = Format-SDCount `
        -Value 0 -Singular "contrôle" -Plural "contrôles"

    Singular = Format-SDCount `
        -Value 1 -Singular "contrôle" -Plural "contrôles"

    Plural = Format-SDCount `
        -Value 5 -Singular "contrôle" -Plural "contrôles"

    Missing = Format-SDCount `
        -Value $null -Singular "contrôle" -Plural "contrôles"
}

Compare-SDTestResults `
    -TestName "Count formatting" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 6: Boolean formatting

$ExpectedResult = [PSCustomObject]@{
    TrueValue  = "Oui"
    FalseValue = "Non"
    Missing    = "—"
}

$ActualResult = [PSCustomObject]@{
    TrueValue  = Format-SDBoolean -Value $true
    FalseValue = Format-SDBoolean -Value $false
    Missing    = Format-SDBoolean -Value $null
}

Compare-SDTestResults `
    -TestName "Boolean formatting" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 7: Diagnostic status labels

$ExpectedResult = [PSCustomObject]@{
    OK       = "Conforme"
    Warning  = "Avertissement"
    Error    = "Erreur"
    Unknown  = "Indéterminé"
    Skipped  = "Ignoré"
    Info     = "Information"
    Invalid  = "Indéterminé"
    Missing  = "—"
}

$ActualResult = [PSCustomObject]@{
    OK       = Format-SDStatusLabel -Value "OK"
    Warning  = Format-SDStatusLabel -Value "Warning"
    Error    = Format-SDStatusLabel -Value "Error"
    Unknown  = Format-SDStatusLabel -Value "Unknown"
    Skipped  = Format-SDStatusLabel -Value "Skipped"
    Info     = Format-SDStatusLabel -Value "Info"
    Invalid  = Format-SDStatusLabel -Value "InvalidStatus"
    Missing  = Format-SDStatusLabel -Value $null
}

Compare-SDTestResults `
    -TestName "Diagnostic status labels" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 8: Network interface status

$ExpectedResult = [PSCustomObject]@{
    Up             = "Active"
    Down           = "Inactive"
    Disconnected   = "Déconnectée"
    Disabled       = "Désactivée"
    NotPresent     = "Absente"
    LowerLayerDown = "Liaison inférieure inactive"
    Invalid        = "Indéterminé"
    Missing        = "—"
}

$ActualResult = [PSCustomObject]@{
    Up             = Format-SDInterfaceStatus -Value "Up"
    Down           = Format-SDInterfaceStatus -Value "Down"
    Disconnected   = Format-SDInterfaceStatus -Value "Disconnected"
    Disabled       = Format-SDInterfaceStatus -Value "Disabled"
    NotPresent     = Format-SDInterfaceStatus -Value "Not Present"
    LowerLayerDown = Format-SDInterfaceStatus -Value "Lower Layer Down"
    Invalid        = Format-SDInterfaceStatus -Value "InvalidStatus"
    Missing        = Format-SDInterfaceStatus -Value $null
}

Compare-SDTestResults `
    -TestName "Network interface status formatting" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 9: DHCP status

$ExpectedResult = [PSCustomObject]@{
    Enabled  = "Activé"
    Disabled = "Désactivé"
    Invalid  = "Indéterminé"
    Missing  = "—"
}

$ActualResult = [PSCustomObject]@{
    Enabled  = Format-SDDHCPStatus -Value "Enabled"
    Disabled = Format-SDDHCPStatus -Value "Disabled"
    Invalid  = Format-SDDHCPStatus -Value "InvalidStatus"
    Missing  = Format-SDDHCPStatus -Value $null
}

Compare-SDTestResults `
    -TestName "DHCP status formatting" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult


# Test 10: Analysis values

$ExpectedResult = [PSCustomObject]@{
    Percentage    = "85,5 %"
    Latency       = "12,5 ms"
    Storage       = "250,5 GiB"
    Text          = "Demo value"
    Zero          = "0 %"
    Missing       = "—"
    Empty         = "—"
    SingleEvent   = "1 événement"
    MultipleEvents = "5 événements"
    SingleGroup   = "1 groupe"
    MultipleGroups = "3 groupes"
    CustomUnit    = "10 MB"
}

$ActualResult = [PSCustomObject]@{
    Percentage = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = 85.5; Unit = "%" }
    )

    Latency = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = 12.5; Unit = "ms" }
    )

    Storage = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = 250.5; Unit = "GiB" }
    )

    Text = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = "Demo value"; Unit = $null }
    )

    Zero = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = 0; Unit = "%" }
    )

    Missing = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = $null; Unit = "%" }
    )

    Empty = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = ""; Unit = $null }
    )

    SingleEvent = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = 1; Unit = "événements" }
    )

    MultipleEvents = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = 5; Unit = "événements" }
    )

    SingleGroup = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = 1; Unit = "groupes" }
    )

    MultipleGroups = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = 3; Unit = "groupes" }
    )

    CustomUnit = Format-SDAnalysisValue -Result (
        [PSCustomObject]@{ Value = 10; Unit = "MB" }
    )
}

Compare-SDTestResults `
    -TestName "Analysis value formatting" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult

Write-Host "`nFormatting test suite passed." -ForegroundColor Green