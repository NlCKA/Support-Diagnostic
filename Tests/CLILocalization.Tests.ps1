. "$PSScriptRoot\TestHelpers.ps1"

$ProjectRoot = Split-Path -Parent $PSScriptRoot

Import-Module "$ProjectRoot\SupportDiagnostic.psm1" -Force

$Passed = 0
$Failed = 0

$Module = Get-Module SupportDiagnostic

# --------------------------------------------------
# Language resolution
# --------------------------------------------------

$LanguageCases = @(
    @{ Culture = 'fr-FR'; Expected = 'fr-FR' }
    @{ Culture = 'en-US'; Expected = 'en-US' }
    @{ Culture = 'fr-CA'; Expected = 'fr-FR' }
    @{ Culture = 'fr-BE'; Expected = 'fr-FR' }
    @{ Culture = 'en-GB'; Expected = 'en-US' }
    @{ Culture = 'de-DE'; Expected = 'en-US' }
    @{ Culture = 'ja-JP'; Expected = 'en-US' }
    @{ Culture = 'es-ES'; Expected = 'en-US' }
)

foreach ($Case in $LanguageCases) {
    $Actual = & $Module {
        param($Culture)

        function Get-UICulture {
            [System.Globalization.CultureInfo]::GetCultureInfo($Culture)
        }

        Resolve-SDLanguage
    } $Case.Culture

    if (Assert-SDTestResult `
        -TestName "Automatic language resolution: $($Case.Culture)" `
        -ExpectedResult $Case.Expected `
        -ActualResult $Actual) {
        $Passed++
    } else {
        $Failed++
    }
}

foreach ($Language in @('fr-FR', 'en-US')) {
    $Actual = & $Module {
        param($RequestedLanguage)

        function Get-UICulture {
            [System.Globalization.CultureInfo]::GetCultureInfo('de-DE')
        }

        Resolve-SDLanguage -Language $RequestedLanguage
    } $Language

    if (Assert-SDTestResult `
        -TestName "Explicit language: $Language" `
        -ExpectedResult $Language `
        -ActualResult $Actual) {
        $Passed++
    } else {
        $Failed++
    }
}

foreach ($InvalidLanguage in @('de-DE', '', ' ')) {
    $Actual = $false

    try {
        Resolve-SDLanguage -Language $InvalidLanguage | Out-Null
    }
    catch {
        $Actual = $_.Exception.Message -like 'Unsupported language:*'
    }

    if (Assert-SDTestResult `
        -TestName "Reject invalid language: '$InvalidLanguage'" `
        -ExpectedResult $true `
        -ActualResult $Actual) {
        $Passed++
    } else {
        $Failed++
    }
}

# --------------------------------------------------
# CLI integration environment
# --------------------------------------------------

$TemporaryRoot = Join-Path `
    ([System.IO.Path]::GetTempPath()) `
    ("SD-CLI-Tests-" + [guid]::NewGuid().ToString())

$OriginalModulePath = $Module.Path

try {
    New-Item -ItemType Directory -Path $TemporaryRoot |
        Out-Null

    $TemporaryCLI = Join-Path $TemporaryRoot 'SupportDiagnostic.ps1'
    $TemporaryModule = Join-Path $TemporaryRoot 'SupportDiagnostic.psm1'

    Copy-Item `
        -LiteralPath "$ProjectRoot\SupportDiagnostic.ps1" `
        -Destination $TemporaryCLI

    Copy-Item `
        -LiteralPath "$ProjectRoot\Localization" `
        -Destination $TemporaryRoot `
        -Recurse

    Copy-Item `
        -LiteralPath "$ProjectRoot\Configuration" `
        -Destination $TemporaryRoot `
        -Recurse

    # Keep test configuration isolated from the real user's .conf.
    $TemporaryConfig = Join-Path $TemporaryRoot 'support-diagnostic.conf'
    $BaseConfig = @'
[General]
Language = Auto

[Reporting]
ViewMode = Detailed
OpenReport = false
OutputFormats =
OutputPath = .
Theme = Auto
'@

    Set-Content -LiteralPath $TemporaryConfig -Value $BaseConfig -Encoding UTF8

    # Mock diagnostic and presentation functions.
    # Real localization functions are preserved.

    $MockModule = @'
. "$PSScriptRoot\Localization\Localization.ps1"
. "$PSScriptRoot\Configuration\Parser.ps1"
. "$PSScriptRoot\Configuration\Schema.ps1"
. "$PSScriptRoot\Configuration\Validation.ps1"
. "$PSScriptRoot\Configuration\Configuration.ps1"

function Get-UICulture {
    [System.Globalization.CultureInfo]::GetCultureInfo(
        $global:SDTestCulture
    )
}

function Invoke-SDDiagnostic {
    [CmdletBinding()]
    param(
        $Localization,
        [hashtable]$Configuration
    )

    $global:SDTestCalls.Add(
        [PSCustomObject]@{
            Function = 'Invoke-SDDiagnostic'
            Language = $Localization.Language
            FallbackLanguage = $Localization.FallbackLanguage
            ConfigTheme = $Configuration.Reporting.Theme
        }
    )

    return [PSCustomObject]@{
        StartedAt = [datetime]'2026-01-01T12:00:00'
    }
}

function Show-SDDiagnostic {
    param(
        $Diagnostic,
        $ViewMode,
        $Localization
    )

    $global:SDTestCalls.Add(
        [PSCustomObject]@{
            Function = 'Show-SDDiagnostic'
            ViewMode = $ViewMode
            Language = $Localization.Language
            FallbackLanguage = $Localization.FallbackLanguage
        }
    )
}

function Export-SDJsonReport {
    [CmdletBinding()]
    param(
        $Diagnostic,
        $Path,
        $Localization
    )

    $global:SDTestCalls.Add(
        [PSCustomObject]@{
            Function = 'Export-SDJsonReport'
            Path = $Path
            Language = $Localization.Language
            FallbackLanguage = $Localization.FallbackLanguage
        }
    )
}

function Export-SDTextReport {
    [CmdletBinding()]
    param(
        $Diagnostic,
        $Path,
        $Localization
    )

    $global:SDTestCalls.Add(
        [PSCustomObject]@{
            Function = 'Export-SDTextReport'
            Path = $Path
            Language = $Localization.Language
            FallbackLanguage = $Localization.FallbackLanguage
        }
    )
}

function Export-SDHtmlReport {
    [CmdletBinding()]
    param(
        $Diagnostic,
        $Path,
        $Localization,
        [switch]$Open,
        [ValidateSet('Auto', 'Light', 'Dark')]
        [string]$Theme = 'Auto'
    )

    $global:SDTestCalls.Add(
        [PSCustomObject]@{
            Function = 'Export-SDHtmlReport'
            Path = $Path
            Theme = $Theme
            Language = $Localization.Language
            FallbackLanguage = $Localization.FallbackLanguage
            Open = $Open.IsPresent
        }
    )

    if ($global:SDTestFailExport) {
        throw 'Simulated export failure'
    }
}

Export-ModuleMember -Function @(
    'Resolve-SDLanguage'
    'Get-SDAvailableLanguages'
    'Get-SDLocalization'
    'Get-SDLocalizedString'
    'Get-SDConfiguration'
    'Invoke-SDDiagnostic'
    'Show-SDDiagnostic'
    'Export-SDJsonReport'
    'Export-SDTextReport'
    'Export-SDHtmlReport'
)
'@

    Set-Content `
        -LiteralPath $TemporaryModule `
        -Value $MockModule `
        -Encoding UTF8

    $global:SDTestCulture = 'en-US'
    $global:SDTestFailExport = $false

    $global:SDTestCalls = New-Object `
        'System.Collections.Generic.List[object]'

    # --------------------------------------------------
    # Localization context propagation
    # --------------------------------------------------

    $IntegrationCases = @(
        @{
            Culture = 'en-US'
            Language = 'fr-FR'
            Expected = 'fr-FR'
        }
        @{
            Culture = 'fr-FR'
            Language = 'en-US'
            Expected = 'en-US'
        }
        @{
            Culture = 'fr-CA'
            Language = $null
            Expected = 'fr-FR'
        }
        @{
            Culture = 'de-DE'
            Language = $null
            Expected = 'en-US'
        }
    )

    $ExpectedFunctions = @(
        'Invoke-SDDiagnostic'
        'Show-SDDiagnostic'
        'Export-SDJsonReport'
        'Export-SDTextReport'
        'Export-SDHtmlReport'
    )

    foreach ($Case in $IntegrationCases) {
        $global:SDTestCulture = $Case.Culture
        $global:SDTestCalls.Clear()

        $Parameters = @{
            OutputFormat = @('Html', 'Txt', 'Json')
            OutputPath = $TemporaryRoot
            OpenReport = $true
        }

        if ($null -ne $Case.Language) {
            $Parameters.Language = $Case.Language
        }

        & $TemporaryCLI @Parameters

        foreach ($FunctionName in $ExpectedFunctions) {
            $Calls = @(
                $global:SDTestCalls | Where-Object {
                    $_.Function -eq $FunctionName
                }
            )

            $Actual = (
                $Calls.Count -eq 1 -and
                $Calls[0].Language -eq $Case.Expected -and
                $Calls[0].FallbackLanguage -eq 'en-US'
            )

            if (Assert-SDTestResult `
                -TestName "$FunctionName localization: $($Case.Expected)" `
                -ExpectedResult $true `
                -ActualResult $Actual) {
                $Passed++
            } else {
                $Failed++
            }
        }

        $DiagnosticCalls = @(
            $global:SDTestCalls | Where-Object {
                $_.Function -eq 'Invoke-SDDiagnostic'
            }
        )

        if (Assert-SDTestResult `
            -TestName 'Diagnostic invoked exactly once' `
            -ExpectedResult 1 `
            -ActualResult $DiagnosticCalls.Count) {
            $Passed++
        } else {
            $Failed++
        }

        $HtmlCall = $global:SDTestCalls | Where-Object {
            $_.Function -eq 'Export-SDHtmlReport'
        }

        if (Assert-SDTestResult `
            -TestName 'OpenReport switch propagation' `
            -ExpectedResult $true `
            -ActualResult $HtmlCall.Open) {
            $Passed++
        } else {
            $Failed++
        }
    }

    # --------------------------------------------------
    # Reporting configuration and explicit CLI overrides

    $ConfiguredOutputPath = Join-Path $TemporaryRoot 'configured-reports'
    $ExplicitOutputPath = Join-Path $TemporaryRoot 'explicit-reports'

    $ReportingConfig = @"
[General]
Language = en-US

[Reporting]
ViewMode = Summary
OpenReport = true
OutputFormats = Html, Json
OutputPath = $ConfiguredOutputPath
Theme = Dark
"@

    Set-Content -LiteralPath $TemporaryConfig -Value $ReportingConfig -Encoding UTF8

    $ReportingCases = @(
        @{
            Name = 'Configured reporting'
            Parameters = @{}
            ExpectedFormats = 'Export-SDHtmlReport,Export-SDJsonReport'
            ExpectedPath = $ConfiguredOutputPath
            ExpectedOpen = $true
            ExpectedTheme = 'Dark'
        }
        @{
            Name = 'Explicit TXT overrides configured formats'
            Parameters = @{ OutputFormat = @('Txt'); OutputPath = $ExplicitOutputPath; ViewMode = 'Detailed' }
            ExpectedFormats = 'Export-SDTextReport'
            ExpectedPath = $ExplicitOutputPath
            ExpectedOpen = $null
            ExpectedTheme = $null
        }
        @{
            Name = 'Explicit false OpenReport overrides configuration'
            Parameters = @{ OutputFormat = @('Html'); OpenReport = $false }
            ExpectedFormats = 'Export-SDHtmlReport'
            ExpectedPath = $ConfiguredOutputPath
            ExpectedOpen = $false
            ExpectedTheme = 'Dark'
        }
    )

    foreach ($Case in $ReportingCases) {
        $global:SDTestCalls.Clear()
        $Parameters = $Case.Parameters
        & $TemporaryCLI @Parameters

        $ExportCalls = @($global:SDTestCalls | Where-Object { $_.Function -like 'Export-SD*Report' })
        $HtmlCalls = @($ExportCalls | Where-Object { $_.Function -eq 'Export-SDHtmlReport' })

        $ShowCalls = @($global:SDTestCalls | Where-Object { $_.Function -eq 'Show-SDDiagnostic' })
        $DiagnosticCalls = @($global:SDTestCalls | Where-Object { $_.Function -eq 'Invoke-SDDiagnostic' })
        $ExpectedViewMode = if ($Parameters.ContainsKey('ViewMode')) { $Parameters.ViewMode } else { 'Summary' }

        $ActualPaths = @($ExportCalls | ForEach-Object { Split-Path -Parent $_.Path } | Sort-Object -Unique)

        $Checks = @(
            @{ Name = 'view mode'; Expected = $ExpectedViewMode; Actual = $(if ($ShowCalls.Count -eq 1) { $ShowCalls[0].ViewMode }) }
            @{ Name = 'configuration passed to diagnostic'; Expected = 'Dark'; Actual = $(if ($DiagnosticCalls.Count -eq 1) { $DiagnosticCalls[0].ConfigTheme }) }
            @{ Name = 'formats'; Expected = $Case.ExpectedFormats; Actual = ($ExportCalls.Function -join ',') }
            @{ Name = 'output path'; Expected = $Case.ExpectedPath; Actual = ($ActualPaths -join ',') }
            @{ Name = 'HTML open switch'; Expected = $Case.ExpectedOpen; Actual = $(if ($HtmlCalls.Count -eq 1) { $HtmlCalls[0].Open }) }
            @{ Name = 'HTML theme'; Expected = $Case.ExpectedTheme; Actual = $(if ($HtmlCalls.Count -eq 1) { $HtmlCalls[0].Theme }) }
        )

        foreach ($Check in $Checks) {
            if (Assert-SDTestResult `
                -TestName "$($Case.Name) - $($Check.Name)" `
                -ExpectedResult $Check.Expected `
                -ActualResult $Check.Actual) {
                $Passed++
            } else {
                $Failed++
            }
        }
    }

    # Empty configured formats disable automatic exports.
    Set-Content -LiteralPath $TemporaryConfig -Value $BaseConfig -Encoding UTF8
    $global:SDTestCalls.Clear()
    & $TemporaryCLI

    $ExportCalls = @($global:SDTestCalls | Where-Object { $_.Function -like 'Export-SD*Report' })
    if (Assert-SDTestResult -TestName 'Empty configured formats - no exports' -ExpectedResult 0 -ActualResult $ExportCalls.Count) {
        $Passed++
    } else {
        $Failed++
    }

    # --------------------------------------------------
    # Localized CLI validation errors
    # --------------------------------------------------

    $ExistingFile = Join-Path $TemporaryRoot 'existing.txt'

    Set-Content `
        -LiteralPath $ExistingFile `
        -Value 'Test fixture'

    $InvalidDirectory = Join-Path $ExistingFile 'reports'

    $ErrorCases = @(
        @{
            Language = 'fr-FR'
            Parameters = @{ OpenReport = $true }
            Expected = "Le paramètre -OpenReport nécessite le format d'export Html."
            Prefix = $false
        }
        @{
            Language = 'en-US'
            Parameters = @{ OpenReport = $true }
            Expected = 'The -OpenReport parameter requires the Html export format.'
            Prefix = $false
        }
        @{
            Language = 'fr-FR'
            Parameters = @{
                OutputFormat = @('Json')
                OutputPath = $ExistingFile
            }
            Expected = 'Le chemin de destination ne correspond pas à un répertoire.'
            Prefix = $false
        }
        @{
            Language = 'en-US'
            Parameters = @{
                OutputFormat = @('Json')
                OutputPath = $ExistingFile
            }
            Expected = 'The output path is not a directory.'
            Prefix = $false
        }
        @{
            Language = 'fr-FR'
            Parameters = @{
                OutputFormat = @('Json')
                OutputPath = $InvalidDirectory
            }
            Expected = 'Impossible de créer le répertoire de destination :'
            Prefix = $true
        }
        @{
            Language = 'en-US'
            Parameters = @{
                OutputFormat = @('Json')
                OutputPath = $InvalidDirectory
            }
            Expected = 'Unable to create the output directory:'
            Prefix = $true
        }
    )

    foreach ($Case in $ErrorCases) {
        $global:SDTestCalls.Clear()

        $Parameters = $Case.Parameters.Clone()
        $Parameters.Language = $Case.Language

        $ActualMessage = ''

        try {
            & $TemporaryCLI @Parameters
        }
        catch {
            $ActualMessage = $_.Exception.Message
        }

        if ($Case.Prefix) {
            $Actual = $ActualMessage.StartsWith($Case.Expected)
        } else {
            $Actual = $ActualMessage -ceq $Case.Expected
        }

        if (Assert-SDTestResult `
            -TestName "CLI error: $($Case.Expected)" `
            -ExpectedResult $true `
            -ActualResult $Actual) {
            $Passed++
        } else {
            $Failed++
        }

        if (Assert-SDTestResult `
            -TestName 'Validation failure prevents diagnostic execution' `
            -ExpectedResult 0 `
            -ActualResult $global:SDTestCalls.Count) {
            $Passed++
        } else {
            $Failed++
        }
    }

    # --------------------------------------------------
    # Localized export warnings
    # --------------------------------------------------

    $WarningCases = @(
        @{
            Language = 'fr-FR'
            Expected = "Impossible d'exporter le rapport Html : Simulated export failure"
        }
        @{
            Language = 'en-US'
            Expected = 'Unable to export the Html report: Simulated export failure'
        }
    )

    foreach ($Case in $WarningCases) {
        $global:SDTestCalls.Clear()
        $global:SDTestFailExport = $true

        $Output = @(
            & $TemporaryCLI `
                -Language $Case.Language `
                -OutputFormat Html, Json `
                -OutputPath $TemporaryRoot 3>&1
        )

        $Warnings = @(
            $Output | Where-Object {
                $_ -is [System.Management.Automation.WarningRecord]
            }
        )

        $Actual = (
            $Warnings.Count -eq 1 -and
            $Warnings[0].Message -ceq $Case.Expected
        )

        if (Assert-SDTestResult `
            -TestName "Localized export warning: $($Case.Language)" `
            -ExpectedResult $true `
            -ActualResult $Actual) {
            $Passed++
        } else {
            $Failed++
        }

        $JsonCalls = @(
            $global:SDTestCalls | Where-Object {
                $_.Function -eq 'Export-SDJsonReport'
            }
        )

        if (Assert-SDTestResult `
            -TestName 'Export continues after another format fails' `
            -ExpectedResult 1 `
            -ActualResult $JsonCalls.Count) {
            $Passed++
        } else {
            $Failed++
        }
    }

    $global:SDTestFailExport = $false

    # --------------------------------------------------
    # CLI invalid language
    # --------------------------------------------------

    foreach ($InvalidLanguage in @('de-DE', '', ' ')) {
        $global:SDTestCalls.Clear()
        $Actual = $false

        try {
            & $TemporaryCLI -Language $InvalidLanguage
        }
        catch {
            $Actual = (
                $_.Exception.Message -like 'Unsupported language:*' -and
                $global:SDTestCalls.Count -eq 0
            )
        }

        if (Assert-SDTestResult `
            -TestName "CLI rejects invalid language: '$InvalidLanguage'" `
            -ExpectedResult $true `
            -ActualResult $Actual) {
            $Passed++
        } else {
            $Failed++
        }
    }
}
finally {
    Get-Module SupportDiagnostic | Where-Object {
        $_.Path -eq $TemporaryModule
    } | Remove-Module -Force

    Remove-Variable `
        -Name SDTestCulture, SDTestCalls, SDTestFailExport `
        -Scope Global `
        -ErrorAction SilentlyContinue

    if (Test-Path -LiteralPath $TemporaryRoot) {
        Remove-Item `
            -LiteralPath $TemporaryRoot `
            -Recurse `
            -Force
    }

    Import-Module $OriginalModulePath -Force
}

# --------------------------------------------------
# Test summary
# --------------------------------------------------

Write-Host ''
Write-Host 'CLI localization test summary'
Write-Host "Passed: $Passed" -ForegroundColor Green

if ($Failed -gt 0) {
    Write-Host "Failed: $Failed" -ForegroundColor Red
    throw "$Failed CLI localization test(s) failed."
}

Write-Host "Failed: $Failed" -ForegroundColor Green