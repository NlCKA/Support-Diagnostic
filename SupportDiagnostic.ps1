[CmdletBinding()]
param(
    [ValidateSet('Detailed', 'Summary')]
    [string] $ViewMode = 'Detailed',

    [ValidateSet('Html', 'Json', 'Txt')]
    [string[]] $OutputFormat,

    [string] $OutputPath = ".",

    [switch] $OpenReport,

    [string] $Language
)

Import-Module -Name "$PSScriptRoot\SupportDiagnostic.psm1" -Force

$Configuration = Get-SDConfiguration

if (-not $PSBoundParameters.ContainsKey('ViewMode')) {
    $ViewMode = $Configuration.Reporting.ViewMode
}

if (-not $PSBoundParameters.ContainsKey('OutputFormat')) {
    $OutputFormat = $Configuration.Reporting.OutputFormats
}

if (-not $PSBoundParameters.ContainsKey('OpenReport') -and
    $OutputFormat -contains 'Html') {
    $OpenReport = $Configuration.Reporting.OpenReport
}

if (-not $PSBoundParameters.ContainsKey('Language')) {
    $Language = $Configuration.General.Language
}

if (-not $PSBoundParameters.ContainsKey('OutputPath')) {
    $OutputPath = $Configuration.Reporting.OutputPath
}

if ($Language -eq 'Auto') {
    $ResolvedLanguage = Resolve-SDLanguage
} else {
    $ResolvedLanguage = Resolve-SDLanguage -Language $Language
}


$Localization = Get-SDLocalization `
    -Language $ResolvedLanguage `
    -FallbackLanguage 'en-US'

function Export-SDReports {
    param (
        [PSCustomObject]$Diagnostic,
        [string[]]$OutputFormat,
        [string]$OutputPath,
        [switch]$OpenReport,

        [parameter(Mandatory=$true)]
        [pscustomObject]$Localization,

        [ValidateSet('Auto', 'Light', 'Dark')]
        [string]$Theme = 'Auto'
    )
    $Date = $Diagnostic.StartedAt.ToString("yyyy-MM-dd_HH-mm-ss")
    $FileName = "diagnostic_${Date}" 
    foreach ($Output in $OutputFormat) {
        try {
            switch ($Output) {
                'Json' { Export-SDJsonReport -Diagnostic $Diagnostic -Path (Join-Path $OutputPath "$FileName.json") -Localization $Localization -ErrorAction Stop }
                'Txt'  { Export-SDTextReport -Diagnostic $Diagnostic -Path (Join-Path $OutputPath "$FileName.txt") -Localization $Localization -ErrorAction Stop }
                'Html' { Export-SDHtmlReport -Diagnostic $Diagnostic -Path (Join-Path $OutputPath "$FileName.html") -Localization $Localization -Open:$OpenReport -Theme $Theme -ErrorAction Stop}
            }
        }
        catch {
            $Message = Get-SDLocalizedString -Key 'CLI.ExportFailed' -Localization $Localization -Arguments @($Output, $_.Exception.Message)
            Write-Warning $Message
        }
    }
}

if ($OpenReport -and $OutputFormat -notcontains "Html") {
    $Message = Get-SDLocalizedString -Key 'CLI.OpenReportRequiresHtml' -Localization $Localization
    throw $Message
}

if ($OutputFormat) {
    if (-not (Test-Path -LiteralPath $OutputPath -PathType Container)) {
        if (Test-Path -LiteralPath $OutputPath -PathType Leaf) {
            $Message = Get-SDLocalizedString -Key 'CLI.OutputPathNotDirectory' -Localization $Localization
            throw $Message
        }

        try {
            New-Item -ItemType Directory -Path $OutputPath -ErrorAction Stop | Out-Null
        }
        catch {
            $Message = Get-SDLocalizedString -Key 'CLI.OutputDirectoryCreationFailed' -Localization $Localization -Arguments @($_.Exception.Message)
            throw $Message
        }
    }
}

$Diagnostic = Invoke-SDDiagnostic -Localization $Localization -Configuration $Configuration
Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode $ViewMode -Localization $Localization

if ($OutputFormat) {
    Export-SDReports `
        -Diagnostic $Diagnostic `
        -OutputFormat $OutputFormat `
        -OutputPath $OutputPath `
        -Localization $Localization `
        -OpenReport:$OpenReport `
        -Theme $Configuration.Reporting.Theme
}


