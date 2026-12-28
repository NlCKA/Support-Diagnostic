$ErrorActionPreference = "Stop"

. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Configuration\Parser.ps1"

function Test-SDIniContent {
    param(
        [AllowEmptyString()]
        [string]$Content,
        [string]$ExpectedError
    )

    $Path = [System.IO.Path]::GetTempFileName()

    try {
        Set-Content -LiteralPath $Path -Value $Content -Encoding UTF8

        if ($ExpectedError) {
            $ActualError = $null

            try {
                $null = Import-SDIniFile -Path $Path
            }
            catch {
                $ActualError = $_.Exception.Message
            }

            $Passed = ($null -ne $ActualError -and $ActualError.Contains($ExpectedError))
            if (-not $Passed) {
                Write-Host "Expected error: $ExpectedError"
                Write-Host "Actual error: $ActualError"
            }
            return $Passed
        }

        return (Import-SDIniFile -Path $Path)
    }
    finally {
        Remove-Item -LiteralPath $Path -Force
    }
}

# Scenario 1 - Valid partial configuration

$Content = @'
# Example configuration

[General]
Language = fr-FR

[Memory]
WarningThreshold = 80
ErrorThreshold = 95

[Network]
DNSDomain = example.com
PingCount = 2

[Reporting]
ViewMode = Detailed
OpenReport = false
'@

$Config = Test-SDIniContent -Content $Content

$Results = @(
    Assert-SDTestResult -TestName "Partial configuration section count" -ExpectedResult 4 -ActualResult $Config.Count
    Assert-SDTestResult -TestName "Read language" -ExpectedResult "fr-FR" -ActualResult $Config.General.Language
    Assert-SDTestResult -TestName "Read memory warning" -ExpectedResult "80" -ActualResult $Config.Memory.WarningThreshold
    Assert-SDTestResult -TestName "Read memory error" -ExpectedResult "95" -ActualResult $Config.Memory.ErrorThreshold
    Assert-SDTestResult -TestName "Read DNS domain" -ExpectedResult "example.com" -ActualResult $Config.Network.DNSDomain
    Assert-SDTestResult -TestName "Read ping count" -ExpectedResult "2" -ActualResult $Config.Network.PingCount
    Assert-SDTestResult -TestName "Read view mode" -ExpectedResult "Detailed" -ActualResult $Config.Reporting.ViewMode
    Assert-SDTestResult -TestName "Read OpenReport" -ExpectedResult "false" -ActualResult $Config.Reporting.OpenReport
)

# Scenario 2 - Comments and whitespace

$Content = @'
    # Comment = ignored
    ; Another comment = ignored

    [ General ]
    Language = fr-FR
'@

$Config = Test-SDIniContent -Content $Content

$Results += @(
    Assert-SDTestResult -TestName "Comments do not create sections" -ExpectedResult 1 -ActualResult $Config.Count
    Assert-SDTestResult -TestName "Comments do not create keys" -ExpectedResult 1 -ActualResult $Config.General.Count
    Assert-SDTestResult -TestName "Whitespace is trimmed" -ExpectedResult "fr-FR" -ActualResult $Config.General.Language
)

# Scenario 3 - Empty values and embedded separators

$Content = @'
[Example]
EmptyValue =
Expression = A=B=C
Message = Configuration personnalisée
'@

$Config = Test-SDIniContent -Content $Content

$Results += @(
    Assert-SDTestResult -TestName "Empty value preserved" -ExpectedResult "" -ActualResult $Config.Example.EmptyValue
    Assert-SDTestResult -TestName "Embedded equals preserved" -ExpectedResult "A=B=C" -ActualResult $Config.Example.Expression
    Assert-SDTestResult -TestName "UTF-8 accents preserved" -ExpectedResult "Configuration personnalisée" -ActualResult $Config.Example.Message
)

# Scenarios 4-9 - Invalid INI syntax

$InvalidCases = @(
    @{
        Name = "Duplicate section"
        Content = "[Memory]`nWarningThreshold = 80`n[Memory]`nErrorThreshold = 95"
        Error = "Line 3: section 'Memory' is already defined."
    }
    @{
        Name = "Duplicate key"
        Content = "[Memory]`nWarningThreshold = 80`nWarningThreshold = 90"
        Error = "Line 3: key 'WarningThreshold' is already defined in section 'Memory'."
    }
    @{
        Name = "Key outside section"
        Content = "Language = fr-FR"
        Error = "Line 1: a parameter must be defined within a section."
    }
    @{
        Name = "Empty section name"
        Content = "[ ]"
        Error = "Line 1: the section name cannot be empty."
    }
    @{
        Name = "Empty key name"
        Content = "[General]`n= fr-FR"
        Error = "Line 2: the key name cannot be empty."
    }
    @{
        Name = "Invalid syntax"
        Content = "[General]`nLanguage fr-FR"
        Error = "Line 2: invalid configuration syntax."
    }
    @{
        Name = "Line numbers include blank lines and comments"
        Content = "# Comment`n`n[General]`n; Comment`nInvalid syntax"
        Error = "Line 5: invalid configuration syntax."
    }
)

foreach ($Case in $InvalidCases) {
    $Actual = Test-SDIniContent -Content $Case.Content -ExpectedError $Case.Error
    $Results += Assert-SDTestResult -TestName $Case.Name -ExpectedResult $true -ActualResult $Actual
}

# Scenario 10 - Missing file

$Path = Join-Path ([System.IO.Path]::GetTempPath()) "$([guid]::NewGuid()).conf"
$Actual = $false

try {
    $null = Import-SDIniFile -Path $Path
}
catch {
    $Actual = $_.Exception.Message.Contains("Unable to read configuration file")
    if (-not $Actual) {
        Write-Host "Actual error: $($_.Exception.Message)"
    }
}

$Results += Assert-SDTestResult -TestName "Missing INI file" -ExpectedResult $true -ActualResult $Actual

# Scenario 11 - Empty configuration

$Config = Test-SDIniContent -Content ""
$Results += Assert-SDTestResult -TestName "Empty configuration" -ExpectedResult 0 -ActualResult $Config.Count

# Scenario 12 - Lists are raw strings at the parsing stage

$Content = @'
[EventLogs]
LogNames = System, Application
Levels = 1, 2

[Services]
MonitoredServices = Spooler, BITS

[Reporting]
OutputFormats =
'@

$Config = Test-SDIniContent -Content $Content

$Results += @(
    Assert-SDTestResult -TestName "Log name list remains a string" -ExpectedResult $true -ActualResult ($Config.EventLogs.LogNames -is [string])
    Assert-SDTestResult -TestName "Raw log name list" -ExpectedResult "System, Application" -ActualResult $Config.EventLogs.LogNames
    Assert-SDTestResult -TestName "Event levels remain a string" -ExpectedResult $true -ActualResult ($Config.EventLogs.Levels -is [string])
    Assert-SDTestResult -TestName "Raw event levels" -ExpectedResult "1, 2" -ActualResult $Config.EventLogs.Levels
    Assert-SDTestResult -TestName "Raw service list" -ExpectedResult "Spooler, BITS" -ActualResult $Config.Services.MonitoredServices
    Assert-SDTestResult -TestName "Empty OutputFormats key exists" -ExpectedResult $true -ActualResult ($Config.Reporting.ContainsKey("OutputFormats"))
    Assert-SDTestResult -TestName "Empty OutputFormats is a raw empty string" -ExpectedResult "" -ActualResult $Config.Reporting.OutputFormats
)

# Scenario 13 - Parser does not validate list contents

$Config = Test-SDIniContent -Content "[EventLogs]`nLevels = 1,,abc"
$Results += Assert-SDTestResult -TestName "Invalid list syntax is left to validation" -ExpectedResult "1,,abc" -ActualResult $Config.EventLogs.Levels

# Test summary

$Passed = @($Results | Where-Object { $_ -eq $true }).Count
$Failed = $Results.Count - $Passed

Write-Host ""
Write-Host "Parser tests: $Passed/$($Results.Count) passed."

if ($Failed -gt 0) {
    throw "$Failed parser test(s) failed."
}
