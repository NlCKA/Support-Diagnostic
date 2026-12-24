$ErrorActionPreference = "Stop"

. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Configuration\Validation.ps1"
. "$PSScriptRoot\..\Localization\Localization.ps1"

function Test-SDConversionError {
    param(
        [AllowEmptyString()]
        [string]$Value,
        [string]$Type,
        [string]$ExpectedError
    )

    try {
        $null = ConvertTo-SDConfigurationValue `
            -Value $Value `
            -Type $Type `
            -ParameterName "Test.Parameter"

        return $false
    }
    catch {
        return $_.Exception.Message.Contains($ExpectedError)
    }
}

$Results = @()

# Scenario 1 - String conversion

$Actual = ConvertTo-SDConfigurationValue `
    -Value "fr-FR" -Type "String" -ParameterName "General.Language"

$Results += @(
    Assert-SDTestResult -ExpectedResult "fr-FR" -ActualResult $Actual
    Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual -is [string])
)

foreach ($Value in @("", "   ")) {
    $Actual = Test-SDConversionError `
        -Value $Value -Type "String" `
        -ExpectedError "Le paramètre 'Test.Parameter' ne peut pas être vide."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual
}

# Scenario 2 - Integer conversion

$IntegerCases = @(
    @{ Input = "2"; Expected = 2 }
    @{ Input = "0"; Expected = 0 }
    @{ Input = "-10"; Expected = -10 }
    @{ Input = "2147483647"; Expected = 2147483647 }
)

foreach ($Case in $IntegerCases) {
    $Actual = ConvertTo-SDConfigurationValue `
        -Value $Case.Input -Type "Integer" -ParameterName "Test.Integer"

    $Results += @(
        Assert-SDTestResult -ExpectedResult $Case.Expected -ActualResult $Actual
        Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual -is [int])
    )
}

foreach ($Value in @("abc", "2.5", "2147483648", "", " ")) {
    $Actual = Test-SDConversionError `
        -Value $Value -Type "Integer" `
        -ExpectedError "Le paramètre 'Test.Parameter' doit être un nombre entier valide."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual
}

# Scenario 3 - Double conversion

$DoubleCases = @(
    @{ Input = "85.5"; Expected = 85.5 }
    @{ Input = "80"; Expected = 80.0 }
    @{ Input = "-12.5"; Expected = -12.5 }
    @{ Input = "0"; Expected = 0.0 }
)

foreach ($Case in $DoubleCases) {
    $Actual = ConvertTo-SDConfigurationValue `
        -Value $Case.Input -Type "Double" -ParameterName "Test.Double"

    $Results += @(
        Assert-SDTestResult -ExpectedResult $Case.Expected -ActualResult $Actual
        Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual -is [double])
    )
}

foreach ($Value in @("abc", "85,5", "NaN", "Infinity", "-Infinity", "1e999", "")) {
    $Actual = Test-SDConversionError `
        -Value $Value -Type "Double" `
        -ExpectedError "Le paramètre 'Test.Parameter' doit être un nombre décimal valide."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual
}

# Scenario 4 - Boolean conversion

$BooleanCases = @(
    @{ Input = "true"; Expected = $true }
    @{ Input = "false"; Expected = $false }
    @{ Input = "TRUE"; Expected = $true }
    @{ Input = "False"; Expected = $false }
)

foreach ($Case in $BooleanCases) {
    $Actual = ConvertTo-SDConfigurationValue `
        -Value $Case.Input -Type "Boolean" -ParameterName "Test.Boolean"

    $Results += @(
        Assert-SDTestResult -ExpectedResult $Case.Expected -ActualResult $Actual
        Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual -is [bool])
    )
}

foreach ($Value in @("1", "0", "yes", "no", "")) {
    $Actual = Test-SDConversionError `
        -Value $Value -Type "Boolean" `
        -ExpectedError "Le paramètre 'Test.Parameter' doit être un booléen valide (true ou false)."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual
}

# Scenario 5 - StringArray conversion

$Actual = ConvertTo-SDConfigurationValue `
    -Value "Spooler, W32Time, Dnscache" `
    -Type "StringArray" `
    -ParameterName "Services.MonitoredServices"

$Results += @(
    Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual -is [string[]])
    Assert-SDTestResult -ExpectedResult 3 -ActualResult $Actual.Count
    Assert-SDTestResult -ExpectedResult "Spooler" -ActualResult $Actual[0]
    Assert-SDTestResult -ExpectedResult "W32Time" -ActualResult $Actual[1]
    Assert-SDTestResult -ExpectedResult "Dnscache" -ActualResult $Actual[2]
)

# Single-element array

$Actual = ConvertTo-SDConfigurationValue `
    -Value "Spooler" `
    -Type "StringArray" `
    -ParameterName "Services.MonitoredServices"

$Results += @(
    Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual -is [string[]])
    Assert-SDTestResult -ExpectedResult 1 -ActualResult $Actual.Count
    Assert-SDTestResult -ExpectedResult "Spooler" -ActualResult $Actual[0]
)

# Whitespace handling

$Actual = ConvertTo-SDConfigurationValue `
    -Value " Spooler , W32Time " `
    -Type "StringArray" `
    -ParameterName "Services.MonitoredServices"

$Results += @(
    Assert-SDTestResult -ExpectedResult 2 -ActualResult $Actual.Count
    Assert-SDTestResult -ExpectedResult "Spooler" -ActualResult $Actual[0]
    Assert-SDTestResult -ExpectedResult "W32Time" -ActualResult $Actual[1]
)

# Invalid arrays

foreach ($Value in @("", " ", "Spooler,", ",Spooler", "Spooler,,W32Time", "Spooler, ,W32Time")) {
    $Actual = Test-SDConversionError `
        -Value $Value -Type "StringArray" `
        -ExpectedError "Le paramètre 'Test.Parameter' doit contenir une liste de valeurs non vides séparées par des virgules."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual
}

# Scenario 6 - Unsupported type

$Actual = Test-SDConversionError `
    -Value "Example" -Type "Unsupported" `
    -ExpectedError "Type de configuration non pris en charge : 'Unsupported'."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

. "$PSScriptRoot\..\Configuration\Schema.ps1"

$Schema = Get-SDConfigurationSchema

function New-SDTestConfiguration {
    return @{
        General = @{
            Language = "fr-FR"
        }
        Memory = @{
            WarningThreshold = "80"
            ErrorThreshold = "95"
        }
        Network = @{
            DNSDomain = "example.com"
            PingCount = "2"
        }
        Reporting = @{
            ViewMode = "Detailed"
            OpenReport = "false"
        }
    }
}

function Test-SDValidationError {
    param(
        [hashtable]$Configuration,
        [hashtable]$Schema,
        [string]$ExpectedError
    )

    try {
        $null = ConvertTo-SDValidatedConfiguration `
            -Configuration $Configuration `
            -Schema $Schema

        return $false
    }
    catch {
        if (-not $_.Exception.Message.Contains($ExpectedError)) {
            Write-Host "Expected error: $ExpectedError"
            Write-Host "Actual error: $($_.Exception.Message)"
            return $false
        }

        return $true
    }
}

# Scenario 7 - Valid configuration

$Configuration = New-SDTestConfiguration

$Actual = ConvertTo-SDValidatedConfiguration `
    -Configuration $Configuration `
    -Schema $Schema

$Results += @(
    Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual -is [hashtable])
    Assert-SDTestResult -ExpectedResult 4 -ActualResult $Actual.Count

    Assert-SDTestResult -ExpectedResult "fr-FR" -ActualResult $Actual.General.Language
    Assert-SDTestResult -ExpectedResult 80.0 -ActualResult $Actual.Memory.WarningThreshold
    Assert-SDTestResult -ExpectedResult 95.0 -ActualResult $Actual.Memory.ErrorThreshold
    Assert-SDTestResult -ExpectedResult "example.com" -ActualResult $Actual.Network.DNSDomain
    Assert-SDTestResult -ExpectedResult 2 -ActualResult $Actual.Network.PingCount
    Assert-SDTestResult -ExpectedResult "Detailed" -ActualResult $Actual.Reporting.ViewMode
    Assert-SDTestResult -ExpectedResult $false -ActualResult $Actual.Reporting.OpenReport

    Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual.Memory.WarningThreshold -is [double])
    Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual.Network.PingCount -is [int])
    Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual.Reporting.OpenReport -is [bool])
)

# Scenario 8 - Original configuration remains unchanged

$Results += @(
    Assert-SDTestResult -ExpectedResult "80" -ActualResult $Configuration.Memory.WarningThreshold
    Assert-SDTestResult -ExpectedResult "2" -ActualResult $Configuration.Network.PingCount
    Assert-SDTestResult -ExpectedResult "false" -ActualResult $Configuration.Reporting.OpenReport
)

$Actual.General.Language = "en-US"

$Results += Assert-SDTestResult `
    -ExpectedResult "fr-FR" `
    -ActualResult $Configuration.General.Language


# Scenario 9 - Unknown section

$Configuration = New-SDTestConfiguration
$Configuration["Unknown"] = @{ Enabled = "true" }

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Section de configuration inconnue : 'Unknown'."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 10 - Unknown parameter

$Configuration = New-SDTestConfiguration
$Configuration.Memory["Unknown"] = "50"

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Paramètre de configuration inconnu : 'Memory.Unknown'."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 11 - Missing section

$Configuration = New-SDTestConfiguration
$Configuration.Remove("Memory")

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Section de configuration manquante : 'Memory'."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 12 - Missing parameter

$Configuration = New-SDTestConfiguration
$Configuration.Memory.Remove("WarningThreshold")

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Paramètre de configuration manquant : 'Memory.WarningThreshold'."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 13 - Invalid numeric boundaries

$BoundaryCases = @(
    @{
        Section = "Memory"
        Key = "WarningThreshold"
        Value = "-1"
        ExpectedError = "Le paramètre 'Memory.WarningThreshold' doit être supérieur ou égal à 0."
    }
    @{
        Section = "Memory"
        Key = "WarningThreshold"
        Value = "100.1"
        ExpectedError = "Le paramètre 'Memory.WarningThreshold' doit être inférieur ou égal à 100."
    }
    @{
        Section = "Network"
        Key = "PingCount"
        Value = "0"
        ExpectedError = "Le paramètre 'Network.PingCount' doit être supérieur ou égal à 1."
    }
    @{
        Section = "Network"
        Key = "PingCount"
        Value = "11"
        ExpectedError = "Le paramètre 'Network.PingCount' doit être inférieur ou égal à 10."
    }
)

foreach ($Case in $BoundaryCases) {
    $Configuration = New-SDTestConfiguration
    $Configuration[$Case.Section][$Case.Key] = $Case.Value

    $Actual = Test-SDValidationError `
        -Configuration $Configuration `
        -Schema $Schema `
        -ExpectedError $Case.ExpectedError

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual
}

# Scenario 14 - Inclusive boundaries

$Configuration = New-SDTestConfiguration
$Configuration.Memory.WarningThreshold = "0"
$Configuration.Memory.ErrorThreshold = "100"
$Configuration.Network.PingCount = "1"

$Actual = ConvertTo-SDValidatedConfiguration `
    -Configuration $Configuration `
    -Schema $Schema

$Results += @(
    Assert-SDTestResult -ExpectedResult 0.0 -ActualResult $Actual.Memory.WarningThreshold
    Assert-SDTestResult -ExpectedResult 100.0 -ActualResult $Actual.Memory.ErrorThreshold
    Assert-SDTestResult -ExpectedResult 1 -ActualResult $Actual.Network.PingCount
)

$Configuration.Network.PingCount = "10"

$Actual = ConvertTo-SDValidatedConfiguration `
    -Configuration $Configuration `
    -Schema $Schema

$Results += Assert-SDTestResult -ExpectedResult 10 -ActualResult $Actual.Network.PingCount

# Scenario 15 - Invalid allowed values

$Configuration = New-SDTestConfiguration
$Configuration.General.Language = "de-DE"

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Le paramètre 'General.Language' doit prendre l'une des valeurs suivantes : $((@('Auto') + @(Get-SDAvailableLanguages)) -join ', ')."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

$Configuration = New-SDTestConfiguration
$Configuration.Reporting.ViewMode = "Unknown"

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Le paramètre 'Reporting.ViewMode' doit prendre l'une des valeurs suivantes : Detailed, Summary."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 16 - Alternative allowed values

$Configuration = New-SDTestConfiguration
$Configuration.General.Language = "en-US"
$Configuration.Reporting.ViewMode = "Summary"

$Actual = ConvertTo-SDValidatedConfiguration `
    -Configuration $Configuration `
    -Schema $Schema

$Results += @(
    Assert-SDTestResult -ExpectedResult "en-US" -ActualResult $Actual.General.Language
    Assert-SDTestResult -ExpectedResult "Summary" -ActualResult $Actual.Reporting.ViewMode
)

# Scenario 17 - Invalid type with full parameter name

$Configuration = New-SDTestConfiguration
$Configuration.Network.PingCount = "abc"

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Le paramètre 'Network.PingCount' doit être un nombre entier valide."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 18 - Custom schema and array preservation

$CustomSchema = @{
    Example = @{
        Items = @{
            Type = "StringArray"
        }
    }
}

$Configuration = @{
    Example = @{
        Items = "ItemA"
    }
}

$Actual = ConvertTo-SDValidatedConfiguration `
    -Configuration $Configuration `
    -Schema $CustomSchema

$Results += @(
    Assert-SDTestResult -ExpectedResult $true -ActualResult ($Actual.Example.Items -is [string[]])
    Assert-SDTestResult -ExpectedResult 1 -ActualResult $Actual.Example.Items.Count
    Assert-SDTestResult -ExpectedResult "ItemA" -ActualResult $Actual.Example.Items[0]
)

# Scenario 19 - Configuration consistency

$ConsistencyCases = @(
    @{ Warning = 80.0; Error = 95.0; Expected = $true }
    @{ Warning = 0.0; Error = 100.0; Expected = $true }
    @{ Warning = 80.0; Error = 80.0; Expected = $false }
    @{ Warning = 95.0; Error = 80.0; Expected = $false }
)

foreach ($Case in $ConsistencyCases) {
    $Configuration = @{
        Memory = @{
            WarningThreshold = $Case.Warning
            ErrorThreshold = $Case.Error
        }
    }

    try {
        $Output = @(Assert-SDConfigurationConsistency -Configuration $Configuration)
        $Actual = $true

        if ($Output.Count -gt 0) {
            throw "Unexpected output from consistency validation."
        }
    }
    catch {
        $ExpectedError = "Le paramètre 'Memory.WarningThreshold' doit être strictement inférieur à 'Memory.ErrorThreshold'."

        if (-not $_.Exception.Message.Contains($ExpectedError)) {
            throw
        }

        $Actual = $false
    }

    $Results += Assert-SDTestResult `
        -ExpectedResult $Case.Expected `
        -ActualResult $Actual
}

# Test summary

$Passed = @($Results | Where-Object { $_ -eq $true }).Count
$Failed = $Results.Count - $Passed

Write-Host ""
Write-Host "Validation tests: $Passed/$($Results.Count) passed."

if ($Failed -gt 0) {
    throw "$Failed validation test(s) failed."
}