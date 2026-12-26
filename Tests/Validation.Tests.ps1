$ErrorActionPreference = "Stop"

. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Configuration\Validation.ps1"
. "$PSScriptRoot\..\Localization\Localization.ps1"

function Test-SDConversionError {
    param(
        [AllowEmptyString()]
        [string]$Value,
        [string]$Type,
        [string]$ExpectedError,
        [bool]$AllowEmpty = $false
    )

    try {
        $null = ConvertTo-SDConfigurationValue `
            -Value $Value `
            -Type $Type `
            -ParameterName "Test.Parameter" -AllowEmpty $AllowEmpty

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

$Results = @()

# Scenario 1 - String conversion

$Actual = ConvertTo-SDConfigurationValue `
    -Value "fr-FR" -Type "String" -ParameterName "General.Language"

$Results += @(
    Assert-SDTestResult -TestName 'Scenario 1 - String conversion - $Actual' -ExpectedResult "fr-FR" -ActualResult $Actual
    Assert-SDTestResult -TestName 'Scenario 1 - String conversion - ($Actual -is [string])' -ExpectedResult $true -ActualResult ($Actual -is [string])
)

foreach ($Value in @("", "   ")) {
    $Actual = Test-SDConversionError `
        -Value $Value -Type "String" `
        -ExpectedError "The parameter 'Test.Parameter' cannot be empty."

    $Results += Assert-SDTestResult -TestName "Scenario 1 - String conversion - invalid input: $Value" -ExpectedResult $true -ActualResult $Actual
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
        Assert-SDTestResult -TestName "Scenario 2 - Integer conversion - value: $($Case.Input)" -ExpectedResult $Case.Expected -ActualResult $Actual
        Assert-SDTestResult -TestName 'Scenario 2 - Integer conversion - ($Actual -is [int])' -ExpectedResult $true -ActualResult ($Actual -is [int])
    )
}

foreach ($Value in @("abc", "2.5", "2147483648", "", " ")) {
    $Actual = Test-SDConversionError `
        -Value $Value -Type "Integer" `
        -ExpectedError "The parameter 'Test.Parameter' must be a valid integer."

    $Results += Assert-SDTestResult -TestName "Scenario 2 - Integer conversion - invalid input: $Value" -ExpectedResult $true -ActualResult $Actual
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
        Assert-SDTestResult -TestName "Scenario 3 - Double conversion - value: $($Case.Input)" -ExpectedResult $Case.Expected -ActualResult $Actual
        Assert-SDTestResult -TestName 'Scenario 3 - Double conversion - ($Actual -is [double])' -ExpectedResult $true -ActualResult ($Actual -is [double])
    )
}

foreach ($Value in @("abc", "85,5", "NaN", "Infinity", "-Infinity", "1e999", "")) {
    $Actual = Test-SDConversionError `
        -Value $Value -Type "Double" `
        -ExpectedError "The parameter 'Test.Parameter' must be a valid decimal number."

    $Results += Assert-SDTestResult -TestName "Scenario 3 - Double conversion - invalid input: $Value" -ExpectedResult $true -ActualResult $Actual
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
        Assert-SDTestResult -TestName "Scenario 4 - Boolean conversion - value: $($Case.Input)" -ExpectedResult $Case.Expected -ActualResult $Actual
        Assert-SDTestResult -TestName 'Scenario 4 - Boolean conversion - ($Actual -is [bool])' -ExpectedResult $true -ActualResult ($Actual -is [bool])
    )
}

foreach ($Value in @("1", "0", "yes", "no", "")) {
    $Actual = Test-SDConversionError `
        -Value $Value -Type "Boolean" `
        -ExpectedError "The parameter 'Test.Parameter' must be a valid boolean (true or false)."

    $Results += Assert-SDTestResult -TestName "Scenario 4 - Boolean conversion - invalid input: $Value" -ExpectedResult $true -ActualResult $Actual
}

# Scenario 5 - StringArray conversion

$Actual = ConvertTo-SDConfigurationValue `
    -Value "Spooler, W32Time, Dnscache" `
    -Type "StringArray" `
    -ParameterName "Services.MonitoredServices"

$Results += @(
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - ($Actual -is [string[]])' -ExpectedResult $true -ActualResult ($Actual -is [string[]])
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - $Actual.Count' -ExpectedResult 3 -ActualResult $Actual.Count
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - $Actual[0]' -ExpectedResult "Spooler" -ActualResult $Actual[0]
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - $Actual[1]' -ExpectedResult "W32Time" -ActualResult $Actual[1]
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - $Actual[2]' -ExpectedResult "Dnscache" -ActualResult $Actual[2]
)

# Single-element array

$Actual = ConvertTo-SDConfigurationValue `
    -Value "Spooler" `
    -Type "StringArray" `
    -ParameterName "Services.MonitoredServices"

$Results += @(
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - ($Actual -is [string[]])' -ExpectedResult $true -ActualResult ($Actual -is [string[]])
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - $Actual.Count' -ExpectedResult 1 -ActualResult $Actual.Count
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - $Actual[0]' -ExpectedResult "Spooler" -ActualResult $Actual[0]
)

# Whitespace handling

$Actual = ConvertTo-SDConfigurationValue `
    -Value " Spooler , W32Time " `
    -Type "StringArray" `
    -ParameterName "Services.MonitoredServices"

$Results += @(
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - $Actual.Count' -ExpectedResult 2 -ActualResult $Actual.Count
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - $Actual[0]' -ExpectedResult "Spooler" -ActualResult $Actual[0]
    Assert-SDTestResult -TestName 'Scenario 5 - StringArray conversion - $Actual[1]' -ExpectedResult "W32Time" -ActualResult $Actual[1]
)

# Invalid arrays

foreach ($Value in @("", " ", "Spooler,", ",Spooler", "Spooler,,W32Time", "Spooler, ,W32Time")) {
    $Actual = Test-SDConversionError `
        -Value $Value -Type "StringArray" `
        -ExpectedError "The parameter 'Test.Parameter' must contain a comma-separated list of non-empty values."

    $Results += Assert-SDTestResult -TestName "Scenario 5 - StringArray conversion - invalid input: $Value" -ExpectedResult $true -ActualResult $Actual
}

# Scenario 6 - Unsupported type

$Actual = Test-SDConversionError `
    -Value "Example" -Type "Unsupported" `
    -ExpectedError "Unsupported configuration type: 'Unsupported'."

$Results += Assert-SDTestResult -TestName 'Scenario 6 - Unsupported type - $Actual' -ExpectedResult $true -ActualResult $Actual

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
        Storage = @{
            WarningThreshold = "20"
            ErrorThreshold = "10"
        }
        Network = @{
            InternetDestination = "198.51.100.10"
            DNSDomain = "example.com"
            PingCount = "2"
            PingTimeout = "1000"
            LatencyWarningThreshold = "150"
            LatencyErrorThreshold = "500"
        }
        EventLogs = @{
            Hours = "24"
            RecurringEventThreshold = "5"
            LogNames = "System, Application"
            Levels = "1, 2"
        }
        Services = @{
            MonitoredServices = "Dhcp, Dnscache, Spooler, EventLog, wuauserv, WlanSvc, Winmgmt, BITS"
        }
        Reporting = @{
            ViewMode = "Detailed"
            OpenReport = "false"
            OutputPath = "."
            OutputFormats = ""
            Theme = "Auto"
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
    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - ($Actual -is [hashtable])' -ExpectedResult $true -ActualResult ($Actual -is [hashtable])
    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - $Actual.Count' -ExpectedResult 7 -ActualResult $Actual.Count

    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - $Actual.General.Language' -ExpectedResult "fr-FR" -ActualResult $Actual.General.Language
    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - $Actual.Memory.WarningThreshold' -ExpectedResult 80.0 -ActualResult $Actual.Memory.WarningThreshold
    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - $Actual.Memory.ErrorThreshold' -ExpectedResult 95.0 -ActualResult $Actual.Memory.ErrorThreshold
    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - $Actual.Network.DNSDomain' -ExpectedResult "example.com" -ActualResult $Actual.Network.DNSDomain
    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - $Actual.Network.PingCount' -ExpectedResult 2 -ActualResult $Actual.Network.PingCount
    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - $Actual.Reporting.ViewMode' -ExpectedResult "Detailed" -ActualResult $Actual.Reporting.ViewMode
    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - $Actual.Reporting.OpenReport' -ExpectedResult $false -ActualResult $Actual.Reporting.OpenReport

    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - ($Actual.Memory.WarningThreshold -is [double])' -ExpectedResult $true -ActualResult ($Actual.Memory.WarningThreshold -is [double])
    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - ($Actual.Network.PingCount -is [int])' -ExpectedResult $true -ActualResult ($Actual.Network.PingCount -is [int])
    Assert-SDTestResult -TestName 'Scenario 7 - Valid configuration - ($Actual.Reporting.OpenReport -is [bool])' -ExpectedResult $true -ActualResult ($Actual.Reporting.OpenReport -is [bool])
)

# Scenario 8 - Original configuration remains unchanged

$Results += @(
    Assert-SDTestResult -TestName 'Scenario 8 - Original configuration remains unchanged - $Configuration.Memory.WarningThreshold' -ExpectedResult "80" -ActualResult $Configuration.Memory.WarningThreshold
    Assert-SDTestResult -TestName 'Scenario 8 - Original configuration remains unchanged - $Configuration.Network.PingCount' -ExpectedResult "2" -ActualResult $Configuration.Network.PingCount
    Assert-SDTestResult -TestName 'Scenario 8 - Original configuration remains unchanged - $Configuration.Reporting.OpenReport' -ExpectedResult "false" -ActualResult $Configuration.Reporting.OpenReport
)

$Actual.General.Language = "en-US"

$Results += Assert-SDTestResult -TestName 'Scenario 8 - Original configuration remains unchanged - $Configuration.General.Language' `
    -ExpectedResult "fr-FR" `
    -ActualResult $Configuration.General.Language


# Scenario 9 - Unknown section

$Configuration = New-SDTestConfiguration
$Configuration["Unknown"] = @{ Enabled = "true" }

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Unknown configuration section: 'Unknown'."

$Results += Assert-SDTestResult -TestName 'Scenario 9 - Unknown section - $Actual' -ExpectedResult $true -ActualResult $Actual

# Scenario 10 - Unknown parameter

$Configuration = New-SDTestConfiguration
$Configuration.Memory["Unknown"] = "50"

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Unknown configuration parameter: 'Memory.Unknown'."

$Results += Assert-SDTestResult -TestName 'Scenario 10 - Unknown parameter - $Actual' -ExpectedResult $true -ActualResult $Actual

# Scenario 11 - Missing section

$Configuration = New-SDTestConfiguration
$Configuration.Remove("Memory")

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Missing configuration section: 'Memory'."

$Results += Assert-SDTestResult -TestName 'Scenario 11 - Missing section - $Actual' -ExpectedResult $true -ActualResult $Actual

# Scenario 12 - Missing parameter

$Configuration = New-SDTestConfiguration
$Configuration.Memory.Remove("WarningThreshold")

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "Missing configuration parameter: 'Memory.WarningThreshold'."

$Results += Assert-SDTestResult -TestName 'Scenario 12 - Missing parameter - $Actual' -ExpectedResult $true -ActualResult $Actual

# Scenario 13 - Invalid numeric boundaries

$BoundaryCases = @(
    @{
        Section = "Memory"
        Key = "WarningThreshold"
        Value = "-1"
        ExpectedError = "The parameter 'Memory.WarningThreshold' must be greater than or equal to 0."
    }
    @{
        Section = "Memory"
        Key = "WarningThreshold"
        Value = "100.1"
        ExpectedError = "The parameter 'Memory.WarningThreshold' must be less than or equal to 100."
    }
    @{
        Section = "Network"
        Key = "PingCount"
        Value = "0"
        ExpectedError = "The parameter 'Network.PingCount' must be greater than or equal to 1."
    }
    @{
        Section = "Network"
        Key = "PingCount"
        Value = "11"
        ExpectedError = "The parameter 'Network.PingCount' must be less than or equal to 10."
    }
)

foreach ($Case in $BoundaryCases) {
    $Configuration = New-SDTestConfiguration
    $Configuration[$Case.Section][$Case.Key] = $Case.Value

    $Actual = Test-SDValidationError `
        -Configuration $Configuration `
        -Schema $Schema `
        -ExpectedError $Case.ExpectedError

    $Results += Assert-SDTestResult -TestName "Invalid boundary: $($Case.Section).$($Case.Key) = $($Case.Value)" -ExpectedResult $true -ActualResult $Actual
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
    Assert-SDTestResult -TestName 'Scenario 14 - Inclusive boundaries - $Actual.Memory.WarningThreshold' -ExpectedResult 0.0 -ActualResult $Actual.Memory.WarningThreshold
    Assert-SDTestResult -TestName 'Scenario 14 - Inclusive boundaries - $Actual.Memory.ErrorThreshold' -ExpectedResult 100.0 -ActualResult $Actual.Memory.ErrorThreshold
    Assert-SDTestResult -TestName 'Scenario 14 - Inclusive boundaries - $Actual.Network.PingCount' -ExpectedResult 1 -ActualResult $Actual.Network.PingCount
)

$Configuration.Network.PingCount = "10"

$Actual = ConvertTo-SDValidatedConfiguration `
    -Configuration $Configuration `
    -Schema $Schema

$Results += Assert-SDTestResult -TestName 'Scenario 14 - Inclusive boundaries - $Actual.Network.PingCount' -ExpectedResult 10 -ActualResult $Actual.Network.PingCount

# Scenario 15 - Invalid allowed values

$Configuration = New-SDTestConfiguration
$Configuration.General.Language = "invalid-language"

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "The parameter 'General.Language' must be one of the following values: $((@('Auto') + @(Get-SDAvailableLanguages)) -join ', ')."

$Results += Assert-SDTestResult -TestName 'Scenario 15 - Invalid allowed values - $Actual' -ExpectedResult $true -ActualResult $Actual

$Configuration = New-SDTestConfiguration
$Configuration.Reporting.ViewMode = "Unknown"

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "The parameter 'Reporting.ViewMode' must be one of the following values: Detailed, Summary."

$Results += Assert-SDTestResult -TestName 'Scenario 15 - Invalid allowed values - $Actual' -ExpectedResult $true -ActualResult $Actual

# Scenario 16 - Alternative allowed values

$Configuration = New-SDTestConfiguration
$Configuration.General.Language = "en-US"
$Configuration.Reporting.ViewMode = "Summary"

$Actual = ConvertTo-SDValidatedConfiguration `
    -Configuration $Configuration `
    -Schema $Schema

$Results += @(
    Assert-SDTestResult -TestName 'Scenario 16 - Alternative allowed values - $Actual.General.Language' -ExpectedResult "en-US" -ActualResult $Actual.General.Language
    Assert-SDTestResult -TestName 'Scenario 16 - Alternative allowed values - $Actual.Reporting.ViewMode' -ExpectedResult "Summary" -ActualResult $Actual.Reporting.ViewMode
)

# Scenario 17 - Invalid type with full parameter name

$Configuration = New-SDTestConfiguration
$Configuration.Network.PingCount = "abc"

$Actual = Test-SDValidationError `
    -Configuration $Configuration `
    -Schema $Schema `
    -ExpectedError "The parameter 'Network.PingCount' must be a valid integer."

$Results += Assert-SDTestResult -TestName 'Scenario 17 - Invalid type with full parameter name - $Actual' -ExpectedResult $true -ActualResult $Actual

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
    Assert-SDTestResult -TestName 'Scenario 18 - Custom schema and array preservation - ($Actual.Example.Items -is [string[]])' -ExpectedResult $true -ActualResult ($Actual.Example.Items -is [string[]])
    Assert-SDTestResult -TestName 'Scenario 18 - Custom schema and array preservation - $Actual.Example.Items.Count' -ExpectedResult 1 -ActualResult $Actual.Example.Items.Count
    Assert-SDTestResult -TestName 'Scenario 18 - Custom schema and array preservation - $Actual.Example.Items[0]' -ExpectedResult "ItemA" -ActualResult $Actual.Example.Items[0]
)

# Scenario 19 - Configuration consistency

$ConsistencyCases = @(
    @{ Warning = 80.0; Error = 95.0; Expected = $true }
    @{ Warning = 0.0; Error = 100.0; Expected = $true }
    @{ Warning = 80.0; Error = 80.0; Expected = $false }
    @{ Warning = 95.0; Error = 80.0; Expected = $false }
)

foreach ($Case in $ConsistencyCases) {
    $Configuration = ConvertTo-SDValidatedConfiguration `
        -Configuration (New-SDTestConfiguration) -Schema $Schema
    $Configuration.Memory.WarningThreshold = $Case.Warning
    $Configuration.Memory.ErrorThreshold = $Case.Error

    try {
        $Output = @(Assert-SDConfigurationConsistency -Configuration $Configuration)
        $Actual = $true

        if ($Output.Count -gt 0) {
            throw "Unexpected output from consistency validation."
        }
    }
    catch {
        $ExpectedError = "The parameter 'Memory.WarningThreshold' must be strictly less than 'Memory.ErrorThreshold'."

        if (-not $_.Exception.Message.Contains($ExpectedError)) {
            throw
        }

        $Actual = $false
    }

    $Results += Assert-SDTestResult -TestName "Memory consistency: $($Case.Warning)/$($Case.Error)" `
        -ExpectedResult $Case.Expected `
        -ActualResult $Actual
}

# Scenario 20 - Optional empty arrays

foreach ($Value in @("", "   ")) {
    $Actual = ConvertTo-SDConfigurationValue -Value $Value -Type "StringArray" -ParameterName "Test.Parameter" -AllowEmpty $true
    $Results += @(
        Assert-SDTestResult -TestName "Optional StringArray retains type" -ExpectedResult $true -ActualResult ($Actual -is [string[]])
        Assert-SDTestResult -TestName "Optional StringArray retains empty array" -ExpectedResult 0 -ActualResult $Actual.Count
    )

    $Actual = ConvertTo-SDConfigurationValue -Value $Value -Type "IntegerArray" -ParameterName "Test.Parameter" -AllowEmpty $true
    $Results += @(
        Assert-SDTestResult -TestName "Optional IntegerArray retains type" -ExpectedResult $true -ActualResult ($Actual -is [int[]])
        Assert-SDTestResult -TestName "Optional IntegerArray retains empty array" -ExpectedResult 0 -ActualResult $Actual.Count
    )
}

foreach ($Value in @("Html,", ",Html", "Html,,Json", "Html, ,Json")) {
    $Actual = Test-SDConversionError -Value $Value -Type "StringArray" -AllowEmpty $true `
        -ExpectedError "The parameter 'Test.Parameter' must contain a comma-separated list of non-empty values."
    $Results += Assert-SDTestResult -TestName "Optional StringArray rejects empty element: $Value" -ExpectedResult $true -ActualResult $Actual
}

# Scenario 21 - IntegerArray conversion

foreach ($Case in @(
    @{ Input = "1, 2, 5"; Expected = "1,2,5"; Count = 3 }
    @{ Input = "2"; Expected = "2"; Count = 1 }
    @{ Input = " -10 , 0 , 2147483647 "; Expected = "-10,0,2147483647"; Count = 3 }
)) {
    $Actual = ConvertTo-SDConfigurationValue -Value $Case.Input -Type "IntegerArray" -ParameterName "Test.Parameter"
    $Results += @(
        Assert-SDTestResult -TestName "IntegerArray type: $($Case.Input)" -ExpectedResult $true -ActualResult ($Actual -is [int[]])
        Assert-SDTestResult -TestName "IntegerArray count: $($Case.Input)" -ExpectedResult $Case.Count -ActualResult $Actual.Count
        Assert-SDTestResult -TestName "IntegerArray values: $($Case.Input)" -ExpectedResult $Case.Expected -ActualResult ($Actual -join ',')
    )
}

foreach ($Value in @("", " ", "1,", ",1", "1,,2", "1, ,2", "1,abc", "1,2.5", "1,2147483648")) {
    $Actual = Test-SDConversionError -Value $Value -Type "IntegerArray" `
        -ExpectedError "The parameter 'Test.Parameter' must contain a comma-separated list of valid integers."
    $Results += Assert-SDTestResult -TestName "Invalid IntegerArray: '$Value'" -ExpectedResult $true -ActualResult $Actual
}

foreach ($Value in @("1,", "1,,2", "1,abc")) {
    $Actual = Test-SDConversionError -Value $Value -Type "IntegerArray" -AllowEmpty $true `
        -ExpectedError "The parameter 'Test.Parameter' must contain a comma-separated list of valid integers."
    $Results += Assert-SDTestResult -TestName "Optional IntegerArray rejects invalid element: $Value" -ExpectedResult $true -ActualResult $Actual
}

# Scenario 22 - Complete schema and configuration

$Configuration = New-SDTestConfiguration
$Actual = ConvertTo-SDValidatedConfiguration -Configuration $Configuration -Schema $Schema
$KeyCount = 0
foreach ($Section in $Actual.Keys) {
    $KeyCount += $Actual[$Section].Count
}

$Results += @(
    Assert-SDTestResult -TestName "Complete configuration - 21 parameters" -ExpectedResult 21 -ActualResult $KeyCount
    Assert-SDTestResult -TestName "Storage warning" -ExpectedResult 20.0 -ActualResult $Actual.Storage.WarningThreshold
    Assert-SDTestResult -TestName "Storage error" -ExpectedResult 10.0 -ActualResult $Actual.Storage.ErrorThreshold
    Assert-SDTestResult -TestName "Internet destination" -ExpectedResult "198.51.100.10" -ActualResult $Actual.Network.InternetDestination
    Assert-SDTestResult -TestName "Ping timeout" -ExpectedResult 1000 -ActualResult $Actual.Network.PingTimeout
    Assert-SDTestResult -TestName "Latency warning" -ExpectedResult 150.0 -ActualResult $Actual.Network.LatencyWarningThreshold
    Assert-SDTestResult -TestName "Latency error" -ExpectedResult 500.0 -ActualResult $Actual.Network.LatencyErrorThreshold
    Assert-SDTestResult -TestName "Event hours" -ExpectedResult 24 -ActualResult $Actual.EventLogs.Hours
    Assert-SDTestResult -TestName "Recurring event threshold" -ExpectedResult 5 -ActualResult $Actual.EventLogs.RecurringEventThreshold
    Assert-SDTestResult -TestName "Log names type" -ExpectedResult $true -ActualResult ($Actual.EventLogs.LogNames -is [string[]])
    Assert-SDTestResult -TestName "Log names" -ExpectedResult "System,Application" -ActualResult ($Actual.EventLogs.LogNames -join ',')
    Assert-SDTestResult -TestName "Event levels type" -ExpectedResult $true -ActualResult ($Actual.EventLogs.Levels -is [int[]])
    Assert-SDTestResult -TestName "Event levels" -ExpectedResult "1,2" -ActualResult ($Actual.EventLogs.Levels -join ',')
    Assert-SDTestResult -TestName "Monitored services type" -ExpectedResult $true -ActualResult ($Actual.Services.MonitoredServices -is [string[]])
    Assert-SDTestResult -TestName "Monitored services" -ExpectedResult "Dhcp,Dnscache,Spooler,EventLog,wuauserv,WlanSvc,Winmgmt,BITS" -ActualResult ($Actual.Services.MonitoredServices -join ',')
    Assert-SDTestResult -TestName "Output path" -ExpectedResult "." -ActualResult $Actual.Reporting.OutputPath
    Assert-SDTestResult -TestName "Output formats type" -ExpectedResult $true -ActualResult ($Actual.Reporting.OutputFormats -is [string[]])
    Assert-SDTestResult -TestName "Output formats empty" -ExpectedResult 0 -ActualResult $Actual.Reporting.OutputFormats.Count
    Assert-SDTestResult -TestName "Theme" -ExpectedResult "Auto" -ActualResult $Actual.Reporting.Theme
    Assert-SDTestResult -TestName "Raw event levels unchanged" -ExpectedResult "1, 2" -ActualResult $Configuration.EventLogs.Levels
    Assert-SDTestResult -TestName "Raw formats unchanged" -ExpectedResult "" -ActualResult $Configuration.Reporting.OutputFormats
)

# Scenario 23 - Additional numeric bounds (including array elements)

$AdditionalBoundaryCases = @(
    @{ Section = "Storage"; Key = "WarningThreshold"; Value = "100.1"; Limit = "less than or equal to 100." }
    @{ Section = "Storage"; Key = "ErrorThreshold"; Value = "-0.1"; Limit = "greater than or equal to 0." }
    @{ Section = "Memory"; Key = "ErrorThreshold"; Value = "101"; Limit = "less than or equal to 100." }
    @{ Section = "Network"; Key = "PingTimeout"; Value = "99"; Limit = "greater than or equal to 100." }
    @{ Section = "Network"; Key = "PingTimeout"; Value = "10001"; Limit = "less than or equal to 10000." }
    @{ Section = "Network"; Key = "LatencyWarningThreshold"; Value = "-1"; Limit = "greater than or equal to 0." }
    @{ Section = "Network"; Key = "LatencyErrorThreshold"; Value = "-1"; Limit = "greater than or equal to 0." }
    @{ Section = "EventLogs"; Key = "Hours"; Value = "0"; Limit = "greater than or equal to 1." }
    @{ Section = "EventLogs"; Key = "Hours"; Value = "169"; Limit = "less than or equal to 168." }
    @{ Section = "EventLogs"; Key = "RecurringEventThreshold"; Value = "1"; Limit = "greater than or equal to 2." }
    @{ Section = "EventLogs"; Key = "Levels"; Value = "1,0"; Limit = "greater than or equal to 1." }
    @{ Section = "EventLogs"; Key = "Levels"; Value = "1,6"; Limit = "less than or equal to 5." }
)

foreach ($Case in $AdditionalBoundaryCases) {
    $Configuration = New-SDTestConfiguration
    $Configuration[$Case.Section][$Case.Key] = $Case.Value
    $Parameter = "$($Case.Section).$($Case.Key)"
    $Actual = Test-SDValidationError -Configuration $Configuration -Schema $Schema `
        -ExpectedError "The parameter '$Parameter' must be $($Case.Limit)"
    $Results += Assert-SDTestResult -TestName "Invalid bound $Parameter = $($Case.Value)" -ExpectedResult $true -ActualResult $Actual
}

$Configuration = New-SDTestConfiguration
$Configuration.Storage.WarningThreshold = "100"
$Configuration.Storage.ErrorThreshold = "0"
$Configuration.Network.PingTimeout = "100"
$Configuration.Network.LatencyWarningThreshold = "0"
$Configuration.EventLogs.Hours = "1"
$Configuration.EventLogs.RecurringEventThreshold = "2"
$Configuration.EventLogs.Levels = "1,5"
$Actual = ConvertTo-SDValidatedConfiguration -Configuration $Configuration -Schema $Schema

$Results += @(
    Assert-SDTestResult -TestName "Storage upper boundary" -ExpectedResult 100.0 -ActualResult $Actual.Storage.WarningThreshold
    Assert-SDTestResult -TestName "Storage lower boundary" -ExpectedResult 0.0 -ActualResult $Actual.Storage.ErrorThreshold
    Assert-SDTestResult -TestName "Ping timeout lower boundary" -ExpectedResult 100 -ActualResult $Actual.Network.PingTimeout
    Assert-SDTestResult -TestName "Latency lower boundary" -ExpectedResult 0.0 -ActualResult $Actual.Network.LatencyWarningThreshold
    Assert-SDTestResult -TestName "Hours lower boundary" -ExpectedResult 1 -ActualResult $Actual.EventLogs.Hours
    Assert-SDTestResult -TestName "Recurring threshold lower boundary" -ExpectedResult 2 -ActualResult $Actual.EventLogs.RecurringEventThreshold
    Assert-SDTestResult -TestName "Event levels inclusive boundaries" -ExpectedResult "1,5" -ActualResult ($Actual.EventLogs.Levels -join ',')
)

$Configuration.Network.PingTimeout = "10000"
$Configuration.EventLogs.Hours = "168"
$Actual = ConvertTo-SDValidatedConfiguration -Configuration $Configuration -Schema $Schema
$Results += @(
    Assert-SDTestResult -TestName "Ping timeout upper boundary" -ExpectedResult 10000 -ActualResult $Actual.Network.PingTimeout
    Assert-SDTestResult -TestName "Hours upper boundary" -ExpectedResult 168 -ActualResult $Actual.EventLogs.Hours
)

# Scenario 24 - Required lists, allowed values and valid alternatives

foreach ($Case in @(
    @{ Section = "EventLogs"; Key = "LogNames"; Value = ""; Error = "must contain a comma-separated list of non-empty values." }
    @{ Section = "EventLogs"; Key = "Levels"; Value = ""; Error = "must contain a comma-separated list of valid integers." }
    @{ Section = "Services"; Key = "MonitoredServices"; Value = " "; Error = "must contain a comma-separated list of non-empty values." }
    @{ Section = "Network"; Key = "InternetDestination"; Value = ""; Error = "cannot be empty." }
    @{ Section = "Reporting"; Key = "OutputPath"; Value = ""; Error = "cannot be empty." }
    @{ Section = "Reporting"; Key = "OutputFormats"; Value = "Html,Invalid"; Error = "must be one of the following values:" }
    @{ Section = "Reporting"; Key = "Theme"; Value = "Invalid"; Error = "must be one of the following values:" }
)) {
    $Configuration = New-SDTestConfiguration
    $Configuration[$Case.Section][$Case.Key] = $Case.Value
    $Parameter = "$($Case.Section).$($Case.Key)"
    $Actual = Test-SDValidationError -Configuration $Configuration -Schema $Schema `
        -ExpectedError "The parameter '$Parameter' $($Case.Error)"
    $Results += Assert-SDTestResult -TestName "Invalid setting $Parameter = '$($Case.Value)'" -ExpectedResult $true -ActualResult $Actual
}

foreach ($Theme in @("Auto", "Light", "Dark")) {
    $Configuration = New-SDTestConfiguration
    $Configuration.General.Language = "Auto"
    $Configuration.Reporting.Theme = $Theme
    $Configuration.Reporting.OutputFormats = "Html, Json, Txt"
    $Configuration.EventLogs.Levels = "2"
    $Actual = ConvertTo-SDValidatedConfiguration -Configuration $Configuration -Schema $Schema

    $Results += @(
        Assert-SDTestResult -TestName "Automatic language supported" -ExpectedResult "Auto" -ActualResult $Actual.General.Language
        Assert-SDTestResult -TestName "Valid theme $Theme" -ExpectedResult $Theme -ActualResult $Actual.Reporting.Theme
        Assert-SDTestResult -TestName "Valid output formats" -ExpectedResult "Html,Json,Txt" -ActualResult ($Actual.Reporting.OutputFormats -join ',')
        Assert-SDTestResult -TestName "Single level retains array type" -ExpectedResult $true -ActualResult ($Actual.EventLogs.Levels -is [int[]])
        Assert-SDTestResult -TestName "Single event level" -ExpectedResult 2 -ActualResult $Actual.EventLogs.Levels[0]
    )
}

# Scenario 25 - Missing new section and missing new parameter

$Configuration = New-SDTestConfiguration
$Configuration.Remove("Storage")
$Actual = Test-SDValidationError -Configuration $Configuration -Schema $Schema -ExpectedError "Missing configuration section: 'Storage'."
$Results += Assert-SDTestResult -TestName "Missing Storage section" -ExpectedResult $true -ActualResult $Actual

$Configuration = New-SDTestConfiguration
$Configuration.Reporting.Remove("OutputFormats")
$Actual = Test-SDValidationError -Configuration $Configuration -Schema $Schema -ExpectedError "Missing configuration parameter: 'Reporting.OutputFormats'."
$Results += Assert-SDTestResult -TestName "Missing required OutputFormats key" -ExpectedResult $true -ActualResult $Actual

# Scenario 26 - Storage and latency configuration consistency

foreach ($Case in @(
    @{ Section = "Storage"; WarningKey = "WarningThreshold"; ErrorKey = "ErrorThreshold"; Warning = 20.0; Error = 10.0; Expected = $true }
    @{ Section = "Storage"; WarningKey = "WarningThreshold"; ErrorKey = "ErrorThreshold"; Warning = 10.0; Error = 10.0; Expected = $false }
    @{ Section = "Storage"; WarningKey = "WarningThreshold"; ErrorKey = "ErrorThreshold"; Warning = 10.0; Error = 20.0; Expected = $false }
    @{ Section = "Network"; WarningKey = "LatencyWarningThreshold"; ErrorKey = "LatencyErrorThreshold"; Warning = 150.0; Error = 500.0; Expected = $true }
    @{ Section = "Network"; WarningKey = "LatencyWarningThreshold"; ErrorKey = "LatencyErrorThreshold"; Warning = 150.0; Error = 150.0; Expected = $false }
    @{ Section = "Network"; WarningKey = "LatencyWarningThreshold"; ErrorKey = "LatencyErrorThreshold"; Warning = 500.0; Error = 150.0; Expected = $false }
)) {
    $Configuration = ConvertTo-SDValidatedConfiguration -Configuration (New-SDTestConfiguration) -Schema $Schema
    $Configuration[$Case.Section][$Case.WarningKey] = $Case.Warning
    $Configuration[$Case.Section][$Case.ErrorKey] = $Case.Error

    try {
        $ConsistencyOutput = @(Assert-SDConfigurationConsistency -Configuration $Configuration)
        if ($ConsistencyOutput.Count -gt 0) {
            throw "Unexpected output from consistency validation."
        }
        $Actual = $true
    }
    catch {
        $Direction = if ($Case.Section -eq "Storage") { "greater" } else { "less" }
        $ExpectedError = "The parameter '$($Case.Section).$($Case.WarningKey)' must be strictly $Direction than '$($Case.Section).$($Case.ErrorKey)'."
        if (-not $_.Exception.Message.Contains($ExpectedError)) {
            throw
        }
        $Actual = $false
    }

    $Results += Assert-SDTestResult -TestName "$($Case.Section) consistency: $($Case.Warning)/$($Case.Error)" -ExpectedResult $Case.Expected -ActualResult $Actual
}


# Test summary

$Passed = @($Results | Where-Object { $_ -eq $true }).Count
$Failed = $Results.Count - $Passed

Write-Host ""
Write-Host "Validation tests: $Passed/$($Results.Count) passed."

if ($Failed -gt 0) {
    throw "$Failed validation test(s) failed."
}
