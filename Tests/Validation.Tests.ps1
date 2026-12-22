$ErrorActionPreference = "Stop"

. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Configuration\Validation.ps1"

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

# Test summary

$Passed = @($Results | Where-Object { $_ -eq $true }).Count
$Failed = $Results.Count - $Passed

Write-Host ""
Write-Host "Validation tests: $Passed/$($Results.Count) passed."

if ($Failed -gt 0) {
    throw "$Failed validation test(s) failed."
}