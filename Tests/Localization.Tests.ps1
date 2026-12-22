$ErrorActionPreference = "Stop"

. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Localization\Localization.ps1"

$Passed = 0
$Failed = 0

$TestPath = Join-Path ([System.IO.Path]::GetTempPath()) (
    "SD-Localization-" + [guid]::NewGuid().ToString()
)

New-Item -Path $TestPath -ItemType Directory | Out-Null

try {
    # Test data

    $FrenchJson = @'
{
    "Common": {
        "Yes": "Oui",
        "No": "Non",
        "FallbackOnly": "Traduction de secours",
        "Empty": "",
        "Whitespace": "   ",
        "Null": null,
        "Number": 42,
        "Boolean": true,
        "Array": ["A", "B"]
    },
    "Rules": {
        "Memory": {
            "HighUsage": "Utilisation élevée de la mémoire : {0} %."
        },
        "Storage": {
            "Available": "Le volume {0} dispose de {1} GiB."
        }
    }
}
'@

    $EnglishJson = @'
{
    "Common": {
        "Yes": "Yes",
        "No": "No",
        "FallbackOnly": "",
        "FrenchOnly": "English translation"
    },
    "Rules": {
        "Memory": {
            "HighUsage": "High memory usage: {0}%."
        },
        "Storage": {
            "Available": "Volume {0} has {1} GiB available."
        }
    }
}
'@

    $FrenchPath = Join-Path $TestPath "fr-FR.json"
    $EnglishPath = Join-Path $TestPath "en-US.json"

    Set-Content -LiteralPath $FrenchPath -Value $FrenchJson -Encoding UTF8
    Set-Content -LiteralPath $EnglishPath -Value $EnglishJson -Encoding UTF8

    Set-Content -LiteralPath (Join-Path $TestPath "de-DE.json") -Value '{}' -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $TestPath "!!!.json") -Value '{}' -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $TestPath "es-ES.txt") -Value '{}' -Encoding UTF8

    $Cases = @()

    # --------------------------------------------------
    # Import-SDLocalization
    # --------------------------------------------------

    $French = Import-SDLocalization -Path $FrenchPath

    $Cases += @{
        Name = "Import - Object type"
        Expected = $true
        Actual = ($French -is [PSCustomObject])
    }

    $Cases += @{
        Name = "Import - Simple property"
        Expected = "Oui"
        Actual = $French.Common.Yes
    }

    $Cases += @{
        Name = "Import - Nested property"
        Expected = "Utilisation élevée de la mémoire : {0} %."
        Actual = $French.Rules.Memory.HighUsage
    }

    $InvalidFiles = @(
        @{ Name = "Malformed JSON"; Content = '{"Common":' }
        @{ Name = "Array root"; Content = '[1, 2, 3]' }
        @{ Name = "Single object array"; Content = '[{"Yes":"Oui"}]' }
        @{ Name = "String root"; Content = '"Hello"' }
        @{ Name = "Number root"; Content = '42' }
        @{ Name = "Boolean root"; Content = 'true' }
        @{ Name = "Null root"; Content = 'null' }
        @{ Name = "Empty file"; Content = '' }
    )

    $InvalidPath = Join-Path $TestPath "invalid.json"

    foreach ($InvalidFile in $InvalidFiles) {
        Set-Content -LiteralPath $InvalidPath `
            -Value $InvalidFile.Content -Encoding UTF8

        $Thrown = $false

        try {
            Import-SDLocalization -Path $InvalidPath | Out-Null
        }
        catch {
            $Thrown = $true
        }

        $Cases += @{
            Name = "Import - $($InvalidFile.Name)"
            Expected = $true
            Actual = $Thrown
        }
    }

    Remove-Item -LiteralPath $InvalidPath

    $Thrown = $false

    try {
        Import-SDLocalization -Path (
            Join-Path $TestPath "missing.json"
        ) | Out-Null
    }
    catch {
        $Thrown = $true
    }

    $Cases += @{
        Name = "Import - Missing file"
        Expected = $true
        Actual = $Thrown
    }

    $Empty = Import-SDLocalization -Path (
        Join-Path $TestPath "de-DE.json"
    )

    $Cases += @{
        Name = "Import - Empty object"
        Expected = $true
        Actual = ($Empty -is [PSCustomObject])
    }

    # --------------------------------------------------
    # Get-SDAvailableLanguages
    # --------------------------------------------------

    $Languages = @(
        Get-SDAvailableLanguages -LocalizationPath $TestPath
    )

    $Cases += @{
        Name = "Discovery - Language count"
        Expected = 3
        Actual = $Languages.Count
    }

    $Cases += @{
        Name = "Discovery - Sorted languages"
        Expected = "de-DE,en-US,fr-FR"
        Actual = ($Languages -join ",")
    }

    $Cases += @{
        Name = "Discovery - Invalid culture excluded"
        Expected = $false
        Actual = ($Languages -contains "!!!")
    }

    $Cases += @{
        Name = "Discovery - Non JSON file excluded"
        Expected = $false
        Actual = ($Languages -contains "es-ES")
    }

    $EmptyDirectory = Join-Path $TestPath "empty"

    New-Item -Path $EmptyDirectory -ItemType Directory | Out-Null

    $Cases += @{
        Name = "Discovery - Empty directory"
        Expected = 0
        Actual = @(Get-SDAvailableLanguages -LocalizationPath $EmptyDirectory).Count
    }

    $Thrown = $false

    try {
        Get-SDAvailableLanguages -LocalizationPath (
            Join-Path $TestPath "missing-directory"
        ) | Out-Null
    }
    catch {
        $Thrown = $true
    }

    $Cases += @{
        Name = "Discovery - Missing directory"
        Expected = $true
        Actual = $Thrown
    }

    # --------------------------------------------------
    # Get-SDLocalization
    # --------------------------------------------------

    $FrenchContext = Get-SDLocalization `
        -Language "fr-FR" `
        -LocalizationPath $TestPath

    $EnglishContext = Get-SDLocalization `
        -Language "en-US" `
        -LocalizationPath $TestPath

    $Cases += @{
        Name = "Context - Default language"
        Expected = "fr-FR"
        Actual = (Get-SDLocalization -LocalizationPath $TestPath).Language
    }

    $Cases += @{
        Name = "Context - Selected language"
        Expected = "en-US"
        Actual = $EnglishContext.Language
    }

    $Cases += @{
        Name = "Context - Fallback language"
        Expected = "fr-FR"
        Actual = $EnglishContext.FallbackLanguage
    }

    $Cases += @{
        Name = "Context - Primary translations"
        Expected = "Yes"
        Actual = $EnglishContext.Translations.Common.Yes
    }

    $Cases += @{
        Name = "Context - Fallback translations"
        Expected = "Oui"
        Actual = $EnglishContext.FallbackTranslations.Common.Yes
    }

    $Cases += @{
        Name = "Context - Same language identifier"
        Expected = "fr-FR"
        Actual = $FrenchContext.FallbackLanguage
    }

    $Cases += @{
        Name = "Context - Same language fallback"
        Expected = "Oui"
        Actual = $FrenchContext.FallbackTranslations.Common.Yes
    }

    $Cases += @{
        Name = "Context - Same translation reference"
        Expected = $true
        Actual = [object]::ReferenceEquals(
            $FrenchContext.Translations,
            $FrenchContext.FallbackTranslations
        )
    }

    $CustomFallback = Get-SDLocalization `
        -Language "fr-FR" `
        -FallbackLanguage "en-US" `
        -LocalizationPath $TestPath

    $Cases += @{
        Name = "Context - Custom fallback language"
        Expected = "en-US"
        Actual = $CustomFallback.FallbackLanguage
    }

    $Cases += @{
        Name = "Context - Custom fallback translations"
        Expected = "Yes"
        Actual = $CustomFallback.FallbackTranslations.Common.Yes
    }

    $InvalidContexts = @(
        @{
            Name = "Unknown primary language"
            Language = "invalid"
            FallbackLanguage = "fr-FR"
        }
        @{
            Name = "Unknown fallback language"
            Language = "fr-FR"
            FallbackLanguage = "invalid"
        }
        @{
            Name = "Primary path traversal"
            Language = "../fr-FR"
            FallbackLanguage = "fr-FR"
        }
        @{
            Name = "Fallback path traversal"
            Language = "fr-FR"
            FallbackLanguage = "../en-US"
        }
    )

    foreach ($InvalidContext in $InvalidContexts) {
        $Thrown = $false

        try {
            Get-SDLocalization `
                -Language $InvalidContext.Language `
                -FallbackLanguage $InvalidContext.FallbackLanguage `
                -LocalizationPath $TestPath | Out-Null
        }
        catch {
            $Thrown = $true
        }

        $Cases += @{
            Name = "Context - $($InvalidContext.Name)"
            Expected = $true
            Actual = $Thrown
        }
    }

    # Available language with invalid JSON content

    $BrokenPath = Join-Path $TestPath "it-IT.json"

    Set-Content -LiteralPath $BrokenPath `
        -Value '{"Invalid":' -Encoding UTF8

    foreach ($Parameters in @(
        @{ Language = "it-IT"; FallbackLanguage = "fr-FR" }
        @{ Language = "fr-FR"; FallbackLanguage = "it-IT" }
    )) {
        $Thrown = $false

        try {
            Get-SDLocalization @Parameters `
                -LocalizationPath $TestPath | Out-Null
        }
        catch {
            $Thrown = $true
        }

        $Cases += @{
            Name = "Context - Broken catalog ($($Parameters.Language)/$($Parameters.FallbackLanguage))"
            Expected = $true
            Actual = $Thrown
        }
    }

    Remove-Item -LiteralPath $BrokenPath

    # --------------------------------------------------
    # Find-SDTranslation
    # --------------------------------------------------

    $FindCases = @(
        @{ Key = "Common.Yes"; Expected = "Oui" }
        @{ Key = "Common.No"; Expected = "Non" }
        @{ Key = "Rules.Memory.HighUsage"; Expected = "Utilisation élevée de la mémoire : {0} %." }
        @{ Key = "Common.Missing"; Expected = $null }
        @{ Key = "Missing.Section"; Expected = $null }
        @{ Key = "Rules.Memory"; Expected = $null }
        @{ Key = "Common.Yes.Invalid"; Expected = $null }
        @{ Key = "Common.Empty"; Expected = $null }
        @{ Key = "Common.Whitespace"; Expected = $null }
        @{ Key = "Common.Null"; Expected = $null }
        @{ Key = "Common.Number"; Expected = $null }
        @{ Key = "Common.Boolean"; Expected = $null }
        @{ Key = "Common.Array"; Expected = $null }
        @{ Key = "Common..Yes"; Expected = $null }
        @{ Key = ".Common.Yes"; Expected = $null }
        @{ Key = "Common.Yes."; Expected = $null }
    )

    foreach ($FindCase in $FindCases) {
        $Cases += @{
            Name = "Find - $($FindCase.Key)"
            Expected = $FindCase.Expected
            Actual = Find-SDTranslation `
                -Translations $French `
                -Key $FindCase.Key
        }
    }

    # --------------------------------------------------
    # Get-SDLocalizedString
    # --------------------------------------------------

    $LocalizationCases = @(
        @{
            Name = "French translation"
            Context = $FrenchContext
            Key = "Common.Yes"
            Expected = "Oui"
        }
        @{
            Name = "English translation"
            Context = $EnglishContext
            Key = "Common.Yes"
            Expected = "Yes"
        }
        @{
            Name = "Empty primary translation"
            Context = $EnglishContext
            Key = "Common.FallbackOnly"
            Expected = "Traduction de secours"
        }
        @{
            Name = "Missing primary translation"
            Context = $CustomFallback
            Key = "Common.FrenchOnly"
            Expected = "English translation"
        }
        @{
            Name = "Missing translation in both catalogs"
            Context = $EnglishContext
            Key = "Common.Missing"
            Expected = "Common.Missing"
        }
        @{
            Name = "Missing translation with identical languages"
            Context = $FrenchContext
            Key = "Common.Missing"
            Expected = "Common.Missing"
        }
        @{
            Name = "Raw template without arguments"
            Context = $FrenchContext
            Key = "Rules.Memory.HighUsage"
            Expected = "Utilisation élevée de la mémoire : {0} %."
        }
    )

    foreach ($LocalizationCase in $LocalizationCases) {
        $Cases += @{
            Name = "Localization - $($LocalizationCase.Name)"
            Expected = $LocalizationCase.Expected
            Actual = Get-SDLocalizedString `
                -Localization $LocalizationCase.Context `
                -Key $LocalizationCase.Key
        }
    }

    # --------------------------------------------------
    # Dynamic formatting
    # --------------------------------------------------

    $FormatCases = @(
        @{
            Name = "French decimal"
            Context = $FrenchContext
            Key = "Rules.Memory.HighUsage"
            Arguments = @(85.5)
            Expected = "Utilisation élevée de la mémoire : 85,5 %."
        }
        @{
            Name = "English decimal"
            Context = $EnglishContext
            Key = "Rules.Memory.HighUsage"
            Arguments = @(85.5)
            Expected = "High memory usage: 85.5%."
        }
        @{
            Name = "French multiple arguments"
            Context = $FrenchContext
            Key = "Rules.Storage.Available"
            Arguments = @("C:", 25.5)
            Expected = "Le volume C: dispose de 25,5 GiB."
        }
        @{
            Name = "English multiple arguments"
            Context = $EnglishContext
            Key = "Rules.Storage.Available"
            Arguments = @("C:", 25.5)
            Expected = "Volume C: has 25.5 GiB available."
        }
        @{
            Name = "Empty arguments"
            Context = $FrenchContext
            Key = "Rules.Memory.HighUsage"
            Arguments = @()
            Expected = "Utilisation élevée de la mémoire : {0} %."
        }
        @{
            Name = "Null arguments"
            Context = $FrenchContext
            Key = "Rules.Memory.HighUsage"
            Arguments = $null
            Expected = "Utilisation élevée de la mémoire : {0} %."
        }
        @{
            Name = "Missing key with arguments"
            Context = $FrenchContext
            Key = "Common.Missing"
            Arguments = @(42)
            Expected = "Common.Missing"
        }
        @{
            Name = "Translation without placeholders"
            Context = $FrenchContext
            Key = "Common.Yes"
            Arguments = @(42)
            Expected = "Oui"
        }
    )

    foreach ($FormatCase in $FormatCases) {
        $Cases += @{
            Name = "Formatting - $($FormatCase.Name)"
            Expected = $FormatCase.Expected
            Actual = Get-SDLocalizedString `
                -Localization $FormatCase.Context `
                -Key $FormatCase.Key `
                -Arguments $FormatCase.Arguments
        }
    }

    # Fallback formatting uses the primary culture

    $GermanContext = Get-SDLocalization `
        -Language "de-DE" `
        -FallbackLanguage "en-US" `
        -LocalizationPath $TestPath

    $Cases += @{
        Name = "Formatting - Fallback uses primary culture"
        Expected = "High memory usage: 85,5%."
        Actual = Get-SDLocalizedString `
            -Localization $GermanContext `
            -Key "Rules.Memory.HighUsage" `
            -Arguments @(85.5)
    }

    $Thrown = $false

    try {
        Get-SDLocalizedString `
            -Localization $FrenchContext `
            -Key "Rules.Storage.Available" `
            -Arguments @("C:") | Out-Null
    }
    catch {
        $Thrown = $true
    }

    $Cases += @{
        Name = "Formatting - Insufficient arguments"
        Expected = $true
        Actual = $Thrown
    }

    # --------------------------------------------------
    # Execute assertions
    # --------------------------------------------------

    foreach ($Case in $Cases) {
        Write-Host "`n$($Case.Name)" -ForegroundColor Cyan

        $Result = Assert-SDTestResult `
            -ExpectedResult $Case.Expected `
            -ActualResult $Case.Actual

        if ($Result) {
            $Passed++
        }
        else {
            $Failed++
        }
    }
}
finally {
    Remove-Item -LiteralPath $TestPath -Recurse -Force
}

Write-Host "`nLocalization test results" -ForegroundColor Cyan
Write-Host "Passed: $Passed" -ForegroundColor Green
Write-Host "Failed: $Failed" -ForegroundColor Red
Write-Host "Total:  $($Passed + $Failed)"

if ($Failed -gt 0) {
    throw "$Failed localization test(s) failed."
}