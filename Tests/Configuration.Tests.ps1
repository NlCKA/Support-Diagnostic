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
    Assert-SDTestResult -ExpectedResult 4 -ActualResult $Config.Count
    Assert-SDTestResult -ExpectedResult "en-US" -ActualResult $Config.General.Language
    Assert-SDTestResult -ExpectedResult "85" -ActualResult $Config.Memory.WarningThreshold
    Assert-SDTestResult -ExpectedResult "95" -ActualResult $Config.Memory.ErrorThreshold
    Assert-SDTestResult -ExpectedResult "90" -ActualResult $Config.Memory.CustomThreshold
    Assert-SDTestResult -ExpectedResult "2" -ActualResult $Config.Network.PingCount
    Assert-SDTestResult -ExpectedResult "false" -ActualResult $Config.Reporting.OpenReport
)

# Scenario 2 - Source configurations remain unchanged

$Results += @(
    Assert-SDTestResult -ExpectedResult 3 -ActualResult $Defaults.Count
    Assert-SDTestResult -ExpectedResult "fr-FR" -ActualResult $Defaults.General.Language
    Assert-SDTestResult -ExpectedResult "80" -ActualResult $Defaults.Memory.WarningThreshold
    Assert-SDTestResult -ExpectedResult 2 -ActualResult $Defaults.Memory.Count
    Assert-SDTestResult -ExpectedResult 2 -ActualResult $Overrides.Memory.Count
)

# Scenario 3 - Independent configuration

$Config.Memory.WarningThreshold = "99"
$Config.Reporting.OpenReport = "true"

$Results += @(
    Assert-SDTestResult -ExpectedResult "80" -ActualResult $Defaults.Memory.WarningThreshold
    Assert-SDTestResult -ExpectedResult "85" -ActualResult $Overrides.Memory.WarningThreshold
    Assert-SDTestResult -ExpectedResult "false" -ActualResult $Overrides.Reporting.OpenReport
)

# Scenario 4 - Empty overrides

$Config = Merge-SDConfiguration -Defaults $Defaults -Overrides @{}

$Results += @(
    Assert-SDTestResult -ExpectedResult 3 -ActualResult $Config.Count
    Assert-SDTestResult -ExpectedResult "fr-FR" -ActualResult $Config.General.Language
    Assert-SDTestResult -ExpectedResult "80" -ActualResult $Config.Memory.WarningThreshold
)

# Scenario 5 - Empty defaults

$Config = Merge-SDConfiguration -Defaults @{} -Overrides $Overrides

$Results += @(
    Assert-SDTestResult -ExpectedResult 3 -ActualResult $Config.Count
    Assert-SDTestResult -ExpectedResult "en-US" -ActualResult $Config.General.Language
    Assert-SDTestResult -ExpectedResult "false" -ActualResult $Config.Reporting.OpenReport
)

# Scenario 6 - Both configurations empty

$Config = Merge-SDConfiguration -Defaults @{} -Overrides @{}

$Results += Assert-SDTestResult -ExpectedResult 0 -ActualResult $Config.Count

# Scenario 7 - Empty value override

$Config = Merge-SDConfiguration -Defaults $Defaults -Overrides @{
    General = @{
        Language = ""
    }
}

$Results += Assert-SDTestResult -ExpectedResult "" -ActualResult $Config.General.Language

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

[Network]
DNSDomain = example.com
PingCount = 2

[Reporting]
ViewMode = Detailed
OpenReport = false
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
        Assert-SDTestResult -ExpectedResult 4 -ActualResult $Config.Count
        Assert-SDTestResult -ExpectedResult "en-US" -ActualResult $Config.General.Language
        Assert-SDTestResult -ExpectedResult 85.0 -ActualResult $Config.Memory.WarningThreshold
        Assert-SDTestResult -ExpectedResult 95.0 -ActualResult $Config.Memory.ErrorThreshold
        Assert-SDTestResult -ExpectedResult "example.com" -ActualResult $Config.Network.DNSDomain
        Assert-SDTestResult -ExpectedResult 2 -ActualResult $Config.Network.PingCount
        Assert-SDTestResult -ExpectedResult "Detailed" -ActualResult $Config.Reporting.ViewMode
        Assert-SDTestResult -ExpectedResult $false -ActualResult $Config.Reporting.OpenReport
    )

    # Scenario 9 - Empty user configuration

    Set-Content -LiteralPath $ConfigPath -Value "" -Encoding UTF8

    $Config = Get-SDConfiguration `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath

    $Results += @(
        Assert-SDTestResult -ExpectedResult 4 -ActualResult $Config.Count
        Assert-SDTestResult -ExpectedResult "fr-FR" -ActualResult $Config.General.Language
        Assert-SDTestResult -ExpectedResult 80.0 -ActualResult $Config.Memory.WarningThreshold
        Assert-SDTestResult -ExpectedResult 95.0 -ActualResult $Config.Memory.ErrorThreshold
        Assert-SDTestResult -ExpectedResult "example.com" -ActualResult $Config.Network.DNSDomain
        Assert-SDTestResult -ExpectedResult 2 -ActualResult $Config.Network.PingCount
        Assert-SDTestResult -ExpectedResult "Detailed" -ActualResult $Config.Reporting.ViewMode
        Assert-SDTestResult -ExpectedResult $false -ActualResult $Config.Reporting.OpenReport
    )

    # Scenario 10 - Missing default configuration

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $MissingPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Impossible de lire le fichier de configuration"

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 11 - Missing explicit user configuration

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $MissingPath `
        -ExpectedError "Le fichier de configuration '$MissingPath' est introuvable."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 12 - Directory instead of configuration file

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $TempDirectory `
        -ExpectedError "Le chemin de configuration '$TempDirectory' désigne un dossier et non un fichier."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 13 - Invalid user configuration syntax

    Set-Content -LiteralPath $ConfigPath -Value "Invalid syntax" -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Ligne 1 : syntaxe de configuration invalide."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 14 - Invalid default configuration syntax

    Set-Content -LiteralPath $DefaultsPath -Value "Invalid syntax" -Encoding UTF8
    Set-Content -LiteralPath $ConfigPath -Value $OverridesContent -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Ligne 1 : syntaxe de configuration invalide."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Restore valid default configuration

    Set-Content -LiteralPath $DefaultsPath -Value $DefaultsContent -Encoding UTF8

    # Scenario 15 - Typed configuration values

    $Config = Get-SDConfiguration `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath

    $Results += @(
        Assert-SDTestResult -ExpectedResult $true -ActualResult ($Config -is [hashtable])
        Assert-SDTestResult -ExpectedResult $true -ActualResult ($Config.General.Language -is [string])
        Assert-SDTestResult -ExpectedResult $true -ActualResult ($Config.Memory.WarningThreshold -is [double])
        Assert-SDTestResult -ExpectedResult $true -ActualResult ($Config.Network.PingCount -is [int])
        Assert-SDTestResult -ExpectedResult $true -ActualResult ($Config.Reporting.OpenReport -is [bool])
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
        -ExpectedError "Section de configuration inconnue : 'Unknown'."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 17 - Unknown parameter

    $Content = @'
[Memory]
CustomThreshold = 90
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Paramètre de configuration inconnu : 'Memory.CustomThreshold'."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 18 - Invalid parameter type

    $Content = @'
[Network]
PingCount = abc
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Le paramètre 'Network.PingCount' doit être un nombre entier valide."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 19 - Invalid numeric boundaries

    $Content = @'
[Memory]
WarningThreshold = 101
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Le paramètre 'Memory.WarningThreshold' doit être inférieur ou égal à 100."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 20 - Invalid allowed value

    $Content = @'
[General]
Language = de-DE
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Le paramètre 'General.Language' doit prendre l'une des valeurs suivantes : $((@('Auto') + @(Get-SDAvailableLanguages)) -join ', ')."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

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
            -ExpectedError "Le paramètre 'Memory.WarningThreshold' doit être strictement inférieur à 'Memory.ErrorThreshold'."

        $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual
    }

    # Scenario 22 - Missing required parameter

    $IncompleteDefaults = $DefaultsContent -replace '(?m)^PingCount = 2\r?$', ''

    Set-Content -LiteralPath $DefaultsPath -Value $IncompleteDefaults -Encoding UTF8
    Set-Content -LiteralPath $ConfigPath -Value "" -Encoding UTF8

    $Actual = Test-SDConfigurationLoadingError `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath `
        -ExpectedError "Paramètre de configuration manquant : 'Network.PingCount'."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 23 - Required parameter supplied by overrides

    $Content = @'
[Network]
PingCount = 4
'@

    Set-Content -LiteralPath $ConfigPath -Value $Content -Encoding UTF8

    $Config = Get-SDConfiguration `
        -DefaultsPath $DefaultsPath `
        -ConfigPath $ConfigPath

    $Results += Assert-SDTestResult -ExpectedResult 4 -ActualResult $Config.Network.PingCount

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
        -ExpectedError "Le paramètre 'Network.DNSDomain' ne peut pas être vide."

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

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
        Assert-SDTestResult -ExpectedResult "en-US" -ActualResult $Config.General.Language
        Assert-SDTestResult -ExpectedResult 82.5 -ActualResult $Config.Memory.WarningThreshold
        Assert-SDTestResult -ExpectedResult 97.5 -ActualResult $Config.Memory.ErrorThreshold
        Assert-SDTestResult -ExpectedResult "example.com" -ActualResult $Config.Network.DNSDomain
        Assert-SDTestResult -ExpectedResult 5 -ActualResult $Config.Network.PingCount
        Assert-SDTestResult -ExpectedResult "Summary" -ActualResult $Config.Reporting.ViewMode
        Assert-SDTestResult -ExpectedResult $true -ActualResult $Config.Reporting.OpenReport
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