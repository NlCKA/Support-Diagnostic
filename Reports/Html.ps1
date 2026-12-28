function Export-SDHtmlReport {
    param (
        [Parameter(Mandatory=$true)]
        [PSCustomObject]$Diagnostic,

        [Parameter(Mandatory=$true)]
        [string]$Path,
        [switch]$Open,

        [pscustomobject]$Localization = (Get-SDLocalization),

        [ValidateSet('Auto', 'Light', 'Dark')]
        [string]$Theme = 'Auto'

    )

    try {
        $Html = Format-SDHtmlReport -Diagnostic $Diagnostic -Localization $Localization -Theme $Theme -ErrorAction Stop
    }
    catch {
        $Message = Get-SDLocalizedString -Key 'HtmlReport.Export.GenerationFailed' -Localization $Localization
        throw "${Message} : $($_.Exception.Message)"
    }
    try {
        $Html | Set-Content -Encoding UTF8 -LiteralPath $Path -ErrorAction Stop
    }
    catch {
        $Message = Get-SDLocalizedString -Key 'HtmlReport.Export.SaveFailed' -Localization $Localization
        throw "${Message} : $($_.Exception.Message)"
    }

    $Message = Get-SDLocalizedString -Key 'HtmlReport.Export.SaveSucceeded' -Localization $Localization
    Write-Host "${Message} : $Path" -ForegroundColor Green

    if ($Open) {
        try {
            Invoke-Item -LiteralPath $Path -ErrorAction Stop
        }
        catch {
            $Message = Get-SDLocalizedString -Key 'HtmlReport.Export.OpenFailed' -Localization $Localization
            throw "${Message} : $($_.Exception.Message)"
        }
    }
}
