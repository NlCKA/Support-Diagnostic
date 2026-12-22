$ErrorActionPreference = "Stop"

. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Configuration\Parser.ps1"

function Test-SDIniContent {
    param(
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

            return ($null -ne $ActualError -and
                $ActualError.Contains($ExpectedError))
        }

        return (Import-SDIniFile -Path $Path)
    }
    finally {
        Remove-Item -LiteralPath $Path -Force
    }
}

# Scenario 1 - Valid configuration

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
    Assert-SDTestResult -ExpectedResult 4 -ActualResult $Config.Count
    Assert-SDTestResult -ExpectedResult "fr-FR" -ActualResult $Config.General.Language
    Assert-SDTestResult -ExpectedResult "80" -ActualResult $Config.Memory.WarningThreshold
    Assert-SDTestResult -ExpectedResult "95" -ActualResult $Config.Memory.ErrorThreshold
    Assert-SDTestResult -ExpectedResult "example.com" -ActualResult $Config.Network.DNSDomain
    Assert-SDTestResult -ExpectedResult "2" -ActualResult $Config.Network.PingCount
    Assert-SDTestResult -ExpectedResult "Detailed" -ActualResult $Config.Reporting.ViewMode
    Assert-SDTestResult -ExpectedResult "false" -ActualResult $Config.Reporting.OpenReport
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
    Assert-SDTestResult -ExpectedResult 1 -ActualResult $Config.Count
    Assert-SDTestResult -ExpectedResult 1 -ActualResult $Config.General.Count
    Assert-SDTestResult -ExpectedResult "fr-FR" -ActualResult $Config.General.Language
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
    Assert-SDTestResult -ExpectedResult "" -ActualResult $Config.Example.EmptyValue
    Assert-SDTestResult -ExpectedResult "A=B=C" -ActualResult $Config.Example.Expression
    Assert-SDTestResult -ExpectedResult "Configuration personnalisée" -ActualResult $Config.Example.Message
)

# Scenario 4 - Duplicate section

$Content = @'
[Memory]
WarningThreshold = 80
[Memory]
ErrorThreshold = 95
'@

$Actual = Test-SDIniContent -Content $Content `
    -ExpectedError "Ligne 3 : la section 'Memory' est déjà déclarée."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 5 - Duplicate key

$Content = @'
[Memory]
WarningThreshold = 80
WarningThreshold = 90
'@

$Actual = Test-SDIniContent -Content $Content `
    -ExpectedError "Ligne 3 : la clé 'WarningThreshold' est déjà déclarée dans la section 'Memory'."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 6 - Key outside a section

$Actual = Test-SDIniContent -Content "Language = fr-FR" `
    -ExpectedError "Ligne 1 : un paramètre doit être déclaré dans une section."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 7 - Empty section name

$Actual = Test-SDIniContent -Content "[ ]" `
    -ExpectedError "Ligne 1 : le nom de la section ne peut pas être vide."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 8 - Empty key name

$Content = @'
[General]
= fr-FR
'@

$Actual = Test-SDIniContent -Content $Content `
    -ExpectedError "Ligne 2 : le nom de la clé ne peut pas être vide."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 9 - Invalid syntax

$Content = @'
[General]
Language fr-FR
'@

$Actual = Test-SDIniContent -Content $Content `
    -ExpectedError "Ligne 2 : syntaxe de configuration invalide."

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 10 - Missing file

$Path = Join-Path ([System.IO.Path]::GetTempPath()) `
    "$([guid]::NewGuid()).conf"

$Actual = $false

try {
    $null = Import-SDIniFile -Path $Path
}
catch {
    $Actual = $_.Exception.Message.Contains(
        "Impossible de lire le fichier de configuration"
    )
}

$Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

# Scenario 11 - Empty configuration

$Config = Test-SDIniContent -Content ""

$Results += Assert-SDTestResult -ExpectedResult 0 -ActualResult $Config.Count

# Test summary

$Passed = @($Results | Where-Object { $_ -eq $true }).Count
$Failed = $Results.Count - $Passed

Write-Host ""
Write-Host "Parser tests: $Passed/$($Results.Count) passed."

if ($Failed -gt 0) {
    throw "$Failed parser test(s) failed."
}