$ErrorActionPreference = "Stop"

. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Configuration\Configuration.ps1"
. "$PSScriptRoot\..\Configuration\Parser.ps1"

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
'@

    $OverridesContent = @'
[General]
Language = en-US

[Memory]
WarningThreshold = 85
'@

    Set-Content -LiteralPath $DefaultsPath -Value $DefaultsContent -Encoding UTF8
    Set-Content -LiteralPath $ConfigPath -Value $OverridesContent -Encoding UTF8

    # Scenario 8 - Load and merge configuration files

    $Config = Get-SDConfiguration -DefaultsPath $DefaultsPath -ConfigPath $ConfigPath

    $Results += @(
        Assert-SDTestResult -ExpectedResult 2 -ActualResult $Config.Count
        Assert-SDTestResult -ExpectedResult "en-US" -ActualResult $Config.General.Language
        Assert-SDTestResult -ExpectedResult "85" -ActualResult $Config.Memory.WarningThreshold
        Assert-SDTestResult -ExpectedResult "95" -ActualResult $Config.Memory.ErrorThreshold
    )

    # Scenario 9 - Empty user configuration

    Set-Content -LiteralPath $ConfigPath -Value "" -Encoding UTF8

    $Config = Get-SDConfiguration -DefaultsPath $DefaultsPath -ConfigPath $ConfigPath

    $Results += @(
        Assert-SDTestResult -ExpectedResult 2 -ActualResult $Config.Count
        Assert-SDTestResult -ExpectedResult "fr-FR" -ActualResult $Config.General.Language
        Assert-SDTestResult -ExpectedResult "80" -ActualResult $Config.Memory.WarningThreshold
        Assert-SDTestResult -ExpectedResult "95" -ActualResult $Config.Memory.ErrorThreshold
    )

    # Scenario 10 - Missing default configuration

    $Actual = $false

    try {
        $null = Get-SDConfiguration -DefaultsPath $MissingPath -ConfigPath $ConfigPath
    }
    catch {
        $Actual = $_.Exception.Message.Contains(
            "Impossible de lire le fichier de configuration"
        )
    }

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 11 - Missing explicit user configuration

    $Actual = $false

    try {
        $null = Get-SDConfiguration -DefaultsPath $DefaultsPath -ConfigPath $MissingPath
    }
    catch {
        $Actual = $_.Exception.Message.Contains(
            "Le fichier de configuration '$MissingPath' est introuvable."
        )
    }

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 12 - Directory instead of configuration file

    $Actual = $false

    try {
        $null = Get-SDConfiguration -DefaultsPath $DefaultsPath -ConfigPath $TempDirectory
    }
    catch {
        $Actual = $_.Exception.Message.Contains(
            "Le chemin de configuration '$TempDirectory' désigne un dossier et non un fichier."
        )
    }

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 13 - Invalid user configuration syntax

    Set-Content -LiteralPath $ConfigPath -Value "Invalid syntax" -Encoding UTF8

    $Actual = $false

    try {
        $null = Get-SDConfiguration -DefaultsPath $DefaultsPath -ConfigPath $ConfigPath
    }
    catch {
        $Actual = $_.Exception.Message.Contains(
            "Ligne 1 : syntaxe de configuration invalide."
        )
    }

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual

    # Scenario 14 - Invalid default configuration syntax

    Set-Content -LiteralPath $DefaultsPath -Value "Invalid syntax" -Encoding UTF8
    Set-Content -LiteralPath $ConfigPath -Value $OverridesContent -Encoding UTF8

    $Actual = $false

    try {
        $null = Get-SDConfiguration -DefaultsPath $DefaultsPath -ConfigPath $ConfigPath
    }
    catch {
        $Actual = $_.Exception.Message.Contains(
            "Ligne 1 : syntaxe de configuration invalide."
        )
    }

    $Results += Assert-SDTestResult -ExpectedResult $true -ActualResult $Actual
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