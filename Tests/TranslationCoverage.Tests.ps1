
$ErrorActionPreference = "Stop"

. "$PSScriptRoot\..\Localization\Localization.ps1"
. "$PSScriptRoot\TestHelpers.ps1"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$LocalizationPath = Join-Path $ProjectRoot "Localization"

$script:TotalCount = 0
$script:FailCount = 0


function Assert-SDCoverageResult {
    param (
        [string]$TestName,
        $ExpectedResult,
        $ActualResult
    )

    $script:TotalCount++

    $Passed = Assert-SDTestResult `
        -TestName $TestName `
        -ExpectedResult $ExpectedResult `
        -ActualResult $ActualResult

    if (-not $Passed) {
        $script:FailCount++
    }
}


function Get-SDTranslationKeys {
    param (
        [PSCustomObject]$Translations,
        [string]$Prefix = ""
    )

    foreach ($Property in $Translations.PSObject.Properties) {
        $Key = if ([string]::IsNullOrWhiteSpace($Prefix)) {
            $Property.Name
        }
        else {
            "$Prefix.$($Property.Name)"
        }

        if ($Property.Value -is [PSCustomObject]) {
            Get-SDTranslationKeys `
                -Translations $Property.Value `
                -Prefix $Key
        }
        else {
            $Key
        }
    }
}


function Get-SDSourceTranslationKeys {
    param (
        [string]$Path
    )

    $Tokens = $null
    $ParseErrors = $null

    $AST = [System.Management.Automation.Language.Parser]::ParseFile(
        $Path,
        [ref]$Tokens,
        [ref]$ParseErrors
    )

    if (@($ParseErrors).Count -gt 0) {
        throw "Unable to parse source file: $Path"
    }

    $Nodes = $AST.FindAll({
        param ($Node)

        $Node -is [System.Management.Automation.Language.StringConstantExpressionAst] -and
        $Node.Value -match '^Rules\.[A-Za-z0-9_.]+$'
    }, $true)

    foreach ($Node in $Nodes) {
        $Node.Value
    }
}


function Get-SDFormatArgumentIndexes {
    param (
        [string]$Translation
    )

    $MatchesFound = [regex]::Matches(
        $Translation,
        '(?<!\{)\{(\d+)(?:,[^}:]+)?(?::[^}]+)?\}'
    )

    $Indexes = foreach ($Match in $MatchesFound) {
        [int]$Match.Groups[1].Value
    }

    return ($Indexes | Sort-Object -Unique)
}


# Load production catalogs

$French = Get-SDLocalization `
    -Language "fr-FR" `
    -FallbackLanguage "fr-FR" `
    -LocalizationPath $LocalizationPath

$English = Get-SDLocalization `
    -Language "en-US" `
    -FallbackLanguage "en-US" `
    -LocalizationPath $LocalizationPath

$FrenchKeys = @(
    Get-SDTranslationKeys -Translations $French.Translations |
        Sort-Object -Unique
)

$EnglishKeys = @(
    Get-SDTranslationKeys -Translations $English.Translations |
        Sort-Object -Unique
)


# Test 1: Catalog key parity

Write-Host "`n[TEST] Catalog key parity" -ForegroundColor Cyan

$AllKeys = @(
    ($FrenchKeys + $EnglishKeys) | Sort-Object -Unique
)

foreach ($Key in $AllKeys) {
    Assert-SDCoverageResult `
        -TestName "French key exists: $Key" `
        -ExpectedResult $true `
        -ActualResult ($Key -cin $FrenchKeys)

    Assert-SDCoverageResult `
        -TestName "English key exists: $Key" `
        -ExpectedResult $true `
        -ActualResult ($Key -cin $EnglishKeys)
}


# Test 2: Valid translation values

Write-Host "`n[TEST] Translation values" -ForegroundColor Cyan

foreach ($Key in $AllKeys) {
    $FrenchValue = Find-SDTranslation `
        -Translations $French.Translations `
        -Key $Key

    $EnglishValue = Find-SDTranslation `
        -Translations $English.Translations `
        -Key $Key

    Assert-SDCoverageResult `
        -TestName "French translation valid: $Key" `
        -ExpectedResult $true `
        -ActualResult (
            $FrenchValue -is [string] -and
            -not [string]::IsNullOrWhiteSpace($FrenchValue)
        )

    Assert-SDCoverageResult `
        -TestName "English translation valid: $Key" `
        -ExpectedResult $true `
        -ActualResult (
            $EnglishValue -is [string] -and
            -not [string]::IsNullOrWhiteSpace($EnglishValue)
        )
}


# Test 3: Source translation coverage

Write-Host "`n[TEST] Source translation coverage" -ForegroundColor Cyan

$SourceFiles = @(
    Get-ChildItem `
        -LiteralPath (Join-Path $ProjectRoot "Core\Rules") `
        -Filter "*.ps1" `
        -File

    Get-Item -LiteralPath (Join-Path $ProjectRoot "Core\Diagnostic.ps1")
)

$SourceKeys = @(
    foreach ($File in $SourceFiles) {
        Get-SDSourceTranslationKeys -Path $File.FullName
    }
)

$SourceKeys = @($SourceKeys | Sort-Object -Unique)

Assert-SDCoverageResult `
    -TestName "Source translation keys detected" `
    -ExpectedResult $true `
    -ActualResult ($SourceKeys.Count -gt 0)

foreach ($Key in $SourceKeys) {
    Assert-SDCoverageResult `
        -TestName "Source key exists in French: $Key" `
        -ExpectedResult $true `
        -ActualResult ($Key -cin $FrenchKeys)

    Assert-SDCoverageResult `
        -TestName "Source key exists in English: $Key" `
        -ExpectedResult $true `
        -ActualResult ($Key -cin $EnglishKeys)
}


# Test 4: Translation resolution without fallback

Write-Host "`n[TEST] Direct translation resolution" -ForegroundColor Cyan

foreach ($Key in $SourceKeys) {
    foreach ($Localization in @($French, $English)) {
        $Translation = Get-SDLocalizedString `
            -Localization $Localization `
            -Key $Key

        Assert-SDCoverageResult `
            -TestName "$($Localization.Language): $Key" `
            -ExpectedResult $true `
            -ActualResult (
                -not [string]::IsNullOrWhiteSpace($Translation) -and
                $Translation -cne $Key
            )
    }
}


# Test 5: Format argument compatibility

Write-Host "`n[TEST] Format argument compatibility" -ForegroundColor Cyan

foreach ($Key in $AllKeys) {
    $FrenchValue = Find-SDTranslation `
        -Translations $French.Translations `
        -Key $Key

    $EnglishValue = Find-SDTranslation `
        -Translations $English.Translations `
        -Key $Key

    if ($null -eq $FrenchValue -or $null -eq $EnglishValue) {
        continue
    }

    $FrenchIndexes = @(
        Get-SDFormatArgumentIndexes -Translation $FrenchValue
    )

    $EnglishIndexes = @(
        Get-SDFormatArgumentIndexes -Translation $EnglishValue
    )

    Assert-SDCoverageResult `
        -TestName "Format arguments: $Key" `
        -ExpectedResult ($FrenchIndexes -join ",") `
        -ActualResult ($EnglishIndexes -join ",")
}


# Final result

$PassedCount = $script:TotalCount - $script:FailCount

if ($script:FailCount -gt 0) {
    throw "Translation coverage failed: $PassedCount/$script:TotalCount assertions passed."
}

Write-Host "`nAll tests passed ($PassedCount/$script:TotalCount)" `
    -ForegroundColor Green

Write-Host "Translation coverage test suite passed." `
    -ForegroundColor Green
