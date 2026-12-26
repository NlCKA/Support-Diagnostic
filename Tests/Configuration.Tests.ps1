$ErrorActionPreference = "Stop"

. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Configuration\Configuration.ps1"
. "$PSScriptRoot\..\Configuration\Parser.ps1"
. "$PSScriptRoot\..\Configuration\Schema.ps1"
. "$PSScriptRoot\..\Configuration\Validation.ps1"
. "$PSScriptRoot\..\Localization\Localization.ps1"

$Defaults = @{
    General = @{
        Language = "fr-FR"
    }
    Memory = @{
        WarningThreshold = "80"
        ErrorThreshold = "95"
    }
    Network = @{
        PingCount = "2"
    }
}

$Overrides = @{
    General = @{
        Language = "en-US"
    }
    Memory = @{
        WarningThreshold = "85"
        CustomThreshold = "90"
    }
    Reporting = @{
        OpenReport = "false"
    }
}

# Scenario 1 - Configuration merge

$Config = Merge-SDConfiguration -Defaults $Defaults -Overrides $Overrides

$Results = @(
    Assert-SDTestResult -TestName 'Scenario 1 - Configuration merge - $Config.Count' -ExpectedResult 4 -ActualResult $Config.Count
    Assert-SDTestResult -TestName 'Scenario 1 - Configuration merge - $Config.General.Language' -ExpectedResult "en-US" -ActualResult $Config.General.Language
    Assert-SDTestResult -TestName 'Scenario 1 - Configuration merge - $Config.Memory.WarningThreshold' -ExpectedResult "85" -ActualResult $Config.Memory.WarningThreshold
    Assert-SDTestResult -TestName 'Scenario 1 - Configuration merge - $Config.Memory.ErrorThreshold' -ExpectedResult "95" -ActualResult $Config.Memory.ErrorThreshold
    Assert-SDTestResult -TestName 'Scenario 1 - Configuration merge - $Config.Memory.CustomThreshold' -ExpectedResult "90" -ActualResult $Config.Memory.CustomThreshold
    Assert-SDTestResult -TestName 'Scenario 1 - Configuration merge - $Config.Network.PingCount' -ExpectedResult "2" -ActualResult $Config.Network.PingCount
    Assert-SDTestResult -TestName 'Scenario 1 - Configuration merge - $Config.Reporting.OpenReport' -ExpectedResult "false" -ActualResult $Config.Reporting.OpenReport
)

# Scenario 2 - Source configurations remain unchanged

$Results += @(
    Assert-SDTestResult -TestName 'Scenario 2 - Source configurations remain unchanged - $Defaults.Count' -ExpectedResult 3 -ActualResult $Defaults.Count
    Assert-SDTestResult -TestName 'Scenario 2 - Source configurations remain unchanged - $Defaults.General.Language' -ExpectedResult "fr-FR" -ActualResult $Defaults.General.Language
    Assert-SDTestResult -TestName 'Scenario 2 - Source configurations remain unchanged - $Defaults.Memory.WarningThreshold' -ExpectedResult "80" -ActualResult $Defaults.Memory.WarningThreshold
    Assert-SDTestResult -TestName 'Scenario 2 - Source configurations remain unchanged - $Defaults.Memory.Count' -ExpectedResult 2 -ActualResult $Defaults.Memory.Count
    Assert-SDTestResult -TestName 'Scenario 2 - Source configurations remain unchanged - $Overrides.Memory.Count' -ExpectedResult 2 -ActualResult $Overrides.Memory.Count
)

# Scenario 3 - Independent configuration

$Config.Memory.WarningThreshold = "99"
$Config.Reporting.OpenReport = "true"

$Results += @(
    Assert-SDTestResult -TestName 'Scenario 3 - Independent configuration - $Defaults.Memory.WarningThreshold' -ExpectedResult "80" -ActualResult $Defaults.Memory.WarningThreshold
    Assert-SDTestResult -TestName 'Scenario 3 - Independent configuration - $Overrides.Memory.WarningThreshold' -ExpectedResult "85" -ActualResult $Overrides.Memory.WarningThreshold
    Assert-SDTestResult -TestName 'Scenario 3 - Independent configuration - $Overrides.Reporting.OpenReport' -ExpectedResult "false" -ActualResult $Overrides.Reporting.OpenReport
)

# Scenario 4 - Empty overrides

$Config = Merge-SDConfiguration -Defaults $Defaults -Overrides @{}

$Results += @(
    Assert-SDTestResult -TestName 'Scenario 4 - Empty overrides - $Config.Count' -ExpectedResult 3 -ActualResult $Config.Count
    Assert-SDTestResult -TestName 'Scenario 4 - Empty overrides - $Config.General.Language' -ExpectedResult "fr-FR" -ActualResult $Config.General.Language
    Assert-SDTestResult -TestName 'Scenario 4 - Empty overrides - $Config.Memory.WarningThreshold' -ExpectedResult "80" -ActualResult $Config.Memory.WarningThreshold
)

# Scenario 5 - Empty defaults

$Config = Merge-SDConfiguration -Defaults @{} -Overrides $Overrides

$Results += @(
    Assert-SDTestResult -TestName 'Scenario 5 - Empty defaults - $Config.Count' -ExpectedResult 3 -ActualResult $Config.Count
    Assert-SDTestResult -TestName 'Scenario 5 - Empty defaults - $Config.General.Language' -ExpectedResult "en-US" -ActualResult $Config.General.Language
    Assert-SDTestResult -TestName 'Scenario 5 - Empty defaults - $Config.Reporting.OpenReport' -ExpectedResult "false" -ActualResult $Config.Reporting.OpenReport
)

# Scenario 6 - Both configurations empty

$Config = Merge-SDConfiguration -Defaults @{} -Overrides @{}

$Results += Assert-SDTestResult -TestName 'Scenario 6 - Both configurations empty - $Config.Count' -ExpectedResult 0 -ActualResult $Config.Count

# Scenario 7 - Empty value override

$Config = Merge-SDConfiguration -Defaults $Defaults -Overrides @{
    General = @{
        Language = ""
    }
}

$Results += Assert-SDTestResult -TestName 'Scenario 7 - Empty value override - $Config.General.Language' -ExpectedResult "" -ActualResult $Config.General.Language

# Configuration loading test helper

function Test-SDConfigurationLoadingError {
    param(
        [string]$DefaultsPath,
        [string]$ConfigPath,
        [string]$ExpectedError
    )

    try {
        $null = Get-SDConfiguration `
            -DefaultsPath $DefaultsPath `
            -ConfigPath $ConfigPath

        Write-Host "Expected error: $ExpectedError"
        Write-Host "Actual error: No exception thrown"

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

# Configuration loading tests

$TempDirectory = Join-Path ([System.IO.Path]::GetTempPath()) `
    "SD-Tests-$([guid]::NewGuid())"

New-Item -Path $TempDirectory -ItemType Directory | Out-Null

try {
    $DefaultsPath = Join-Path $TempDirectory "Defaults.conf"
    $ConfigPath = Join-Path $TempDirectory "support-diagnostic.conf"
    $MissingPath = Join-Path $TempDirectory "missing.conf"

    $DefaultsContent = @'
[General]
Language = fr-FR

[Memory]
WarningThreshold = 80
ErrorThreshold = 95

[Storage]
WarningThreshold = 20
ErrorThreshold = 10

[Network]
InternetDestination = 198.51.100.10
DNSDomain = example.com
PingCount = 2
PingTimeout = 1000
LatencyWarningThreshold = 150
LatencyErrorThreshold = 500

[EventLogs]
Hours = 24
RecurringEventThreshold = 5
LogNames = System, Application
Levels = 1, 2

[Services]
MonitoredServices = Dhcp, Dnscache, Spooler, EventLog, wuauserv, WlanSvc, Winmgmt, BITS

[Reporting]
ViewMode = Detailed
OpenReport = false
OutputPath = .
OutputFormats =
Theme = Auto
'@

    $OverridesContent = @'
[General]
Language = en-US

[Memory]
WarningThreshold = 85
'@

    Set-Content -LiteralPath $DefaultsPath -Value $DefaultsContent -Encoding UTF8
    Set-Content -LiteralPath $ConfigPath -Value $OverridesContent -Encoding UTF8

    # Scenario 8 - Load, merge and validate configuration files

    $Config = Get-SDConfiguration `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath

    $Results += @(
        Assert-SDTestResult -TestName 'Scenario 8 - Load, merge and validate configuration files - $Config.Count' -ExpectedResult 7 -ActualResult $Config.Count
        Assert-SDTestResult -TestName 'Scenario 8 - Load, merge and validate configuration files - $Config.General.Language' -ExpectedResult "en-US" -ActualResult $Config.General.Language
        Assert-SDTestResult -TestName 'Scenario 8 - Load, merge and validate configuration files - $Config.Memory.WarningThreshold' -ExpectedResult 85.0 -ActualResult $Config.Memory.WarningThreshold
        Assert-SDTestResult -TestName 'Scenario 8 - Load, merge and validate configuration files - $Config.Memory.ErrorThreshold' -ExpectedResult 95.0 -ActualResult $Config.Memory.ErrorThreshold
        Assert-SDTestResult -TestName 'Scenario 8 - Load, merge and validate configuration files - $Config.Network.DNSDomain' -ExpectedResult "example.com" -ActualResult $Config.Network.DNSDomain
        Assert-SDTestResult -TestName 'Scenario 8 - Load, merge and validate configuration files - $Config.Network.PingCount' -ExpectedResult 2 -ActualResult $Config.Network.PingCount
        Assert-SDTestResult -TestName 'Scenario 8 - Load, merge and validate configuration files - $Config.Reporting.ViewMode' -ExpectedResult "Detailed" -ActualResult $Config.Reporting.ViewMode
        Assert-SDTestResult -TestName 'Scenario 8 - Load, merge and validate configuration files - $Config.Reporting.OpenReport' -ExpectedResult $false -ActualResult $Config.Reporting.OpenReport
    )

    # Scenario 9 - Empty user configuration

    Set-Content -LiteralPath $ConfigPath -Value "" -Encoding UTF8

    $Config = Get-SDConfiguration `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath

    $Results += @(
        Assert-SDTestResult -TestName 'Scenario 9 - Empty user configuration - $Config.Count' -ExpectedResult 7 -ActualResult $Config.Count
        Assert-SDTestResult -TestName 'Scenario 9 - Empty user configuration - $Config.General.Language' -ExpectedResult "fr-FR" -ActualResult $Config.General.Language
        Assert-SDTestResult -TestName 'Scenario 9 - Empty user configuration - $Config.Memory.WarningThreshold' -ExpectedResult 80.0 -ActualResult $Config.Memory.WarningThreshold
        Assert-SDTestResult -TestName 'Scenario 9 - Empty user configuration - $Config.Memory.ErrorThreshold' -ExpectedResult 95.0 -ActualResult $Config.Memory.ErrorThreshold
        Assert-SDTestResult -TestName 'Scenario 9 - Empty user configuration - $Config.Network.DNSDomain' -ExpectedResult "example.com" -ActualResult $Config.Network.DNSDomain
        Assert-SDTestResult -TestName 'Scenario 9 - Empty user configuration - $Config.Network.PingCount' -ExpectedResult 2 -ActualResult $Config.Network.PingCount
        Assert-SDTestResult -TestName 'Scenario 9 - Empty user configuration - $Config.Reporting.ViewMode' -ExpectedResult "Detailed" -ActualResult $Config.Reporting.ViewMode
        Assert-SDTestResult -TestName 'Scenario 9 - Empty user configuration - $Config.Reporting.OpenReport' -ExpectedResult $false -ActualResult $Config.Reporting.OpenReport
    )

    # Scenario 10 - Missing default configuration

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $MissingPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Unable to read configuration file"

    $Results += Assert-SDTestResult -TestName 'Scenario 10 - Missing default configuration - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 11 - Missing explicit user configuration

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $MissingPath `
        -ExpectedError "Configuration file '$MissingPath' was not found."

    $Results += Assert-SDTestResult -TestName 'Scenario 11 - Missing explicit user configuration - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 12 - Directory instead of configuration file

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $TempDirectory `
        -ExpectedError "The configuration path '$TempDirectory' points to a directory instead of a file."

    $Results += Assert-SDTestResult -TestName 'Scenario 12 - Directory instead of configuration file - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 13 - Invalid user configuration syntax

    Set-Content -LiteralPath $ConfigPath -Value "Invalid syntax" -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Line 1: invalid configuration syntax."

    $Results += Assert-SDTestResult -TestName 'Scenario 13 - Invalid user configuration syntax - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 14 - Invalid default configuration syntax

    Set-Content -LiteralPath $DefaultsPath -Value "Invalid syntax" -Encoding UTF8
    Set-Content -LiteralPath $ConfigPath -Value $OverridesContent -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Line 1: invalid configuration syntax."

    $Results += Assert-SDTestResult -TestName 'Scenario 14 - Invalid default configuration syntax - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Restore valid default configuration

    Set-Content -LiteralPath $DefaultsPath -Value $DefaultsContent -Encoding UTF8

    # Scenario 15 - Typed configuration values

    $Config = Get-SDConfiguration `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath

    $Results += @(
        Assert-SDTestResult -TestName 'Scenario 15 - Typed configuration values - ($Config -is [hashtable])' -ExpectedResult $true -ActualResult ($Config -is [hashtable])
        Assert-SDTestResult -TestName 'Scenario 15 - Typed configuration values - ($Config.General.Language -is [string])' -ExpectedResult $true -ActualResult ($Config.General.Language -is [string])
        Assert-SDTestResult -TestName 'Scenario 15 - Typed configuration values - ($Config.Memory.WarningThreshold -is [double])' -ExpectedResult $true -ActualResult ($Config.Memory.WarningThreshold -is [double])
        Assert-SDTestResult -TestName 'Scenario 15 - Typed configuration values - ($Config.Network.PingCount -is [int])' -ExpectedResult $true -ActualResult ($Config.Network.PingCount -is [int])
        Assert-SDTestResult -TestName 'Scenario 15 - Typed configuration values - ($Config.Reporting.OpenReport -is [bool])' -ExpectedResult $true -ActualResult ($Config.Reporting.OpenReport -is [bool])
    )

    # Scenario 16 - Unknown section

    $Content = @'
[Unknown]
Enabled = true
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Unknown configuration section: 'Unknown'."

    $Results += Assert-SDTestResult -TestName 'Scenario 16 - Unknown section - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 17 - Unknown parameter

    $Content = @'
[Memory]
CustomThreshold = 90
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Unknown configuration parameter: 'Memory.CustomThreshold'."

    $Results += Assert-SDTestResult -TestName 'Scenario 17 - Unknown parameter - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 18 - Invalid parameter type

    $Content = @'
[Network]
PingCount = abc
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "The parameter 'Network.PingCount' must be a valid integer."

    $Results += Assert-SDTestResult -TestName 'Scenario 18 - Invalid parameter type - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 19 - Invalid numeric boundaries

    $Content = @'
[Memory]
WarningThreshold = 101
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "The parameter 'Memory.WarningThreshold' must be less than or equal to 100."

    $Results += Assert-SDTestResult -TestName 'Scenario 19 - Invalid numeric boundaries - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 20 - Invalid allowed value

    $Content = @'
[General]
Language = invalid-language
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "The parameter 'General.Language' must be one of the following values: $((@('Auto') + @(Get-SDAvailableLanguages)) -join ', ')."

    $Results += Assert-SDTestResult -TestName 'Scenario 20 - Invalid allowed value - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 21 - Inconsistent memory thresholds

    foreach ($Threshold in @("95", "99")) {
        $Content = @"
[Memory]
WarningThreshold = $Threshold
"@

        Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

        $Actual = Test-SDConfigurationLoadingError `
            -DefaultsPath $DefaultsPath `
            -ConfigPath $ConfigPath `
            -ExpectedError "The parameter 'Memory.WarningThreshold' must be strictly less than 'Memory.ErrorThreshold'."

        $Results += Assert-SDTestResult -TestName "Inconsistent memory threshold: $Threshold" -ExpectedResult $true -ActualResult $Actual
    }

    # Scenario 22 - Missing required parameter

    $IncompleteDefaults = $DefaultsContent -replace '(?m)^PingCount = 2\r?$', ''

    Set-Content -LiteralPath $DefaultsPath -Value $IncompleteDefaults -Encoding UTF8
    Set-Content -LiteralPath $ConfigPath -Value "" -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Missing configuration parameter: 'Network.PingCount'."

    $Results += Assert-SDTestResult -TestName 'Scenario 22 - Missing required parameter - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 23 - Required parameter supplied by overrides

    $Content = @'
[Network]
PingCount = 4
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Config = Get-SDConfiguration `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath

    $Results += Assert-SDTestResult -TestName 'Scenario 23 - Required parameter supplied by overrides - $Config.Network.PingCount' -ExpectedResult 4 -ActualResult $Config.Network.PingCount

    # Restore valid default configuration

    Set-Content -LiteralPath $DefaultsPath -Value $DefaultsContent -Encoding UTF8

    # Scenario 24 - Empty value rejected after merging

    $Content = @'
[Network]
DNSDomain =
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "The parameter 'Network.DNSDomain' cannot be empty."

    $Results += Assert-SDTestResult -TestName 'Scenario 24 - Empty value rejected after merging - $Actual' -ExpectedResult $true -ActualResult $Actual

    # Scenario 25 - Multiple typed overrides

    $Content = @'
[General]
Language = en-US

[Memory]
WarningThreshold = 82.5
ErrorThreshold = 97.5

[Network]
PingCount = 5

[Reporting]
ViewMode = Summary
OpenReport = true
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Config = Get-SDConfiguration `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath

    $Results += @(
        Assert-SDTestResult -TestName 'Scenario 25 - Multiple typed overrides - $Config.General.Language' -ExpectedResult "en-US" -ActualResult $Config.General.Language
        Assert-SDTestResult -TestName 'Scenario 25 - Multiple typed overrides - $Config.Memory.WarningThreshold' -ExpectedResult 82.5 -ActualResult $Config.Memory.WarningThreshold
        Assert-SDTestResult -TestName 'Scenario 25 - Multiple typed overrides - $Config.Memory.ErrorThreshold' -ExpectedResult 97.5 -ActualResult $Config.Memory.ErrorThreshold
        Assert-SDTestResult -TestName 'Scenario 25 - Multiple typed overrides - $Config.Network.DNSDomain' -ExpectedResult "example.com" -ActualResult $Config.Network.DNSDomain
        Assert-SDTestResult -TestName 'Scenario 25 - Multiple typed overrides - $Config.Network.PingCount' -ExpectedResult 5 -ActualResult $Config.Network.PingCount
        Assert-SDTestResult -TestName 'Scenario 25 - Multiple typed overrides - $Config.Reporting.ViewMode' -ExpectedResult "Summary" -ActualResult $Config.Reporting.ViewMode
        Assert-SDTestResult -TestName 'Scenario 25 - Multiple typed overrides - $Config.Reporting.OpenReport' -ExpectedResult $true -ActualResult $Config.Reporting.OpenReport
    )

    # Scenario 26 - Override new settings and replace lists

    $Content = @'
[General]
Language = Auto

[Storage]
WarningThreshold = 25
ErrorThreshold = 15

[Network]
InternetDestination = 203.0.113.10
DNSDomain = example.org
PingTimeout = 2500
LatencyWarningThreshold = 200
LatencyErrorThreshold = 600

[EventLogs]
Hours = 48
RecurringEventThreshold = 3
LogNames = Application
Levels = 2, 3

[Services]
MonitoredServices = Spooler, BITS

[Reporting]
OutputPath = reports
OutputFormats = Html, Json
Theme = Dark
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8
    $Config = Get-SDConfiguration -DefaultsPath $DefaultsPath -ConfigPath $ConfigPath

    $Results += @(
        Assert-SDTestResult -TestName "Override language" -ExpectedResult "Auto" -ActualResult $Config.General.Language
        Assert-SDTestResult -TestName "Override storage warning" -ExpectedResult 25.0 -ActualResult $Config.Storage.WarningThreshold
        Assert-SDTestResult -TestName "Override storage error" -ExpectedResult 15.0 -ActualResult $Config.Storage.ErrorThreshold
        Assert-SDTestResult -TestName "Override Internet destination" -ExpectedResult "203.0.113.10" -ActualResult $Config.Network.InternetDestination
        Assert-SDTestResult -TestName "Override DNS domain" -ExpectedResult "example.org" -ActualResult $Config.Network.DNSDomain
        Assert-SDTestResult -TestName "Preserve ping count" -ExpectedResult 2 -ActualResult $Config.Network.PingCount
        Assert-SDTestResult -TestName "Override ping timeout" -ExpectedResult 2500 -ActualResult $Config.Network.PingTimeout
        Assert-SDTestResult -TestName "Override latency warning" -ExpectedResult 200.0 -ActualResult $Config.Network.LatencyWarningThreshold
        Assert-SDTestResult -TestName "Override latency error" -ExpectedResult 600.0 -ActualResult $Config.Network.LatencyErrorThreshold
        Assert-SDTestResult -TestName "Override event hours" -ExpectedResult 48 -ActualResult $Config.EventLogs.Hours
        Assert-SDTestResult -TestName "Override recurring threshold" -ExpectedResult 3 -ActualResult $Config.EventLogs.RecurringEventThreshold
        Assert-SDTestResult -TestName "Log names typed array" -ExpectedResult $true -ActualResult ($Config.EventLogs.LogNames -is [string[]])
        Assert-SDTestResult -TestName "Replace log names rather than append" -ExpectedResult "Application" -ActualResult ($Config.EventLogs.LogNames -join ',')
        Assert-SDTestResult -TestName "Event levels typed array" -ExpectedResult $true -ActualResult ($Config.EventLogs.Levels -is [int[]])
        Assert-SDTestResult -TestName "Replace event levels" -ExpectedResult "2,3" -ActualResult ($Config.EventLogs.Levels -join ',')
        Assert-SDTestResult -TestName "Replace services" -ExpectedResult "Spooler,BITS" -ActualResult ($Config.Services.MonitoredServices -join ',')
        Assert-SDTestResult -TestName "Override output path" -ExpectedResult "reports" -ActualResult $Config.Reporting.OutputPath
        Assert-SDTestResult -TestName "Output formats typed array" -ExpectedResult $true -ActualResult ($Config.Reporting.OutputFormats -is [string[]])
        Assert-SDTestResult -TestName "Override output formats" -ExpectedResult "Html,Json" -ActualResult ($Config.Reporting.OutputFormats -join ',')
        Assert-SDTestResult -TestName "Override theme" -ExpectedResult "Dark" -ActualResult $Config.Reporting.Theme
        Assert-SDTestResult -TestName "Preserve view mode" -ExpectedResult "Detailed" -ActualResult $Config.Reporting.ViewMode
        Assert-SDTestResult -TestName "Preserve open report" -ExpectedResult $false -ActualResult $Config.Reporting.OpenReport
    )

    # Scenario 27 - Explicit empty list removes inherited output formats

    $DefaultsWithFormats = $DefaultsContent -replace '(?m)^OutputFormats =\r?$','OutputFormats = Html, Txt'
    Set-Content -LiteralPath $DefaultsPath -Value $DefaultsWithFormats -Encoding UTF8
    Set-Content -LiteralPath $ConfigPath -Value "" -Encoding UTF8
    $Config = Get-SDConfiguration -DefaultsPath $DefaultsPath -ConfigPath $ConfigPath
    $Results += Assert-SDTestResult -TestName "Nonempty default output formats" -ExpectedResult "Html,Txt" -ActualResult ($Config.Reporting.OutputFormats -join ',')

    Set-Content -LiteralPath $ConfigPath -Value "[Reporting]`nOutputFormats =" -Encoding UTF8
    $Config = Get-SDConfiguration -DefaultsPath $DefaultsPath -ConfigPath $ConfigPath
    $Results += @(
        Assert-SDTestResult -TestName "Empty override has array type" -ExpectedResult $true -ActualResult ($Config.Reporting.OutputFormats -is [string[]])
        Assert-SDTestResult -TestName "Empty override clears default formats" -ExpectedResult 0 -ActualResult $Config.Reporting.OutputFormats.Count
    )

    Set-Content -LiteralPath $DefaultsPath -Value $DefaultsContent -Encoding UTF8

    # Scenario 28 - Invalid new settings after merge

    foreach ($Case in @(
        @{ Content = "[Storage]`nWarningThreshold = 10"; Error = "The parameter 'Storage.WarningThreshold' must be strictly greater than 'Storage.ErrorThreshold'." }
        @{ Content = "[Storage]`nWarningThreshold = 5"; Error = "The parameter 'Storage.WarningThreshold' must be strictly greater than 'Storage.ErrorThreshold'." }
        @{ Content = "[Network]`nLatencyWarningThreshold = 500"; Error = "The parameter 'Network.LatencyWarningThreshold' must be strictly less than 'Network.LatencyErrorThreshold'." }
        @{ Content = "[Network]`nLatencyWarningThreshold = 600"; Error = "The parameter 'Network.LatencyWarningThreshold' must be strictly less than 'Network.LatencyErrorThreshold'." }
        @{ Content = "[Network]`nPingTimeout = 99"; Error = "The parameter 'Network.PingTimeout' must be greater than or equal to 100." }
        @{ Content = "[EventLogs]`nLevels = 1, 6"; Error = "The parameter 'EventLogs.Levels' must be less than or equal to 5." }
        @{ Content = "[EventLogs]`nLevels = 1, abc"; Error = "The parameter 'EventLogs.Levels' must contain a comma-separated list of valid integers." }
        @{ Content = "[EventLogs]`nLogNames ="; Error = "The parameter 'EventLogs.LogNames' must contain a comma-separated list of non-empty values." }
        @{ Content = "[Services]`nMonitoredServices ="; Error = "The parameter 'Services.MonitoredServices' must contain a comma-separated list of non-empty values." }
        @{ Content = "[Reporting]`nOutputFormats = Html, Invalid"; Error = "The parameter 'Reporting.OutputFormats' must be one of the following values:" }
        @{ Content = "[Reporting]`nTheme = Invalid"; Error = "The parameter 'Reporting.Theme' must be one of the following values:" }
    )) {
        Set-Content -LiteralPath $ConfigPath -Value $Case.Content -Encoding UTF8
        $Actual = Test-SDConfigurationLoadingError -DefaultsPath $DefaultsPath -ConfigPath $ConfigPath -ExpectedError $Case.Error
        $Results += Assert-SDTestResult -TestName ("Invalid override: " + ($Case.Content -replace "`n", " ")) -ExpectedResult $true -ActualResult $Actual
    }

    # Scenario 29 - Validate the project's real defaults in isolation
    # Always supply a temporary empty user file: never read a developer's personal config.

    Set-Content -LiteralPath $ConfigPath -Value "" -Encoding UTF8
    $Config = Get-SDConfiguration -ConfigPath $ConfigPath
    $KeyCount = 0
    foreach ($Section in $Config.Keys) {
        $KeyCount += $Config[$Section].Count
    }
    $Results += @(
        Assert-SDTestResult -TestName "Shipped defaults - 7 sections" -ExpectedResult 7 -ActualResult $Config.Count
        Assert-SDTestResult -TestName "Shipped defaults - 21 parameters" -ExpectedResult 21 -ActualResult $KeyCount
        Assert-SDTestResult -TestName "Shipped defaults - automatic language" -ExpectedResult "Auto" -ActualResult $Config.General.Language
        Assert-SDTestResult -TestName "Shipped defaults - output formats type" -ExpectedResult $true -ActualResult ($Config.Reporting.OutputFormats -is [string[]])
        Assert-SDTestResult -TestName "Shipped defaults - no automatic export" -ExpectedResult 0 -ActualResult $Config.Reporting.OutputFormats.Count
        Assert-SDTestResult -TestName "Shipped defaults - levels type" -ExpectedResult $true -ActualResult ($Config.EventLogs.Levels -is [int[]])
        Assert-SDTestResult -TestName "Shipped defaults - services type" -ExpectedResult $true -ActualResult ($Config.Services.MonitoredServices -is [string[]])
        Assert-SDTestResult -TestName "Shipped defaults - log names type" -ExpectedResult $true -ActualResult ($Config.EventLogs.LogNames -is [string[]])
    )

}
finally {
    Remove-Item -LiteralPath $TempDirectory -Recurse -Force
}

# Test summary

$Passed = @($Results | Where-Object { $_ -eq $true }).Count
$Failed = $Results.Count - $Passed

Write-Host ""
Write-Host "Configuration tests: $Passed/$($Results.Count) passed."

if ($Failed -gt 0) {
    throw "$Failed configuration test(s) failed."
}
