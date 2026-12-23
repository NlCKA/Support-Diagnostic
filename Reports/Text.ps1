function Export-SDTextReport {
    param (
        [parameter(Mandatory=$true)][PSCustomObject]$Diagnostic,
        [parameter(Mandatory=$true)][string]$Path,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    try {
        $Text = Format-SDTextReport -Diagnostic $Diagnostic -Localization $Localization -ErrorAction Stop
    }
    catch {
        throw (Get-SDLocalizedString -Key "TextReport.Export.GenerationFailed" -Localization $Localization)
    }

    try {
        Set-Content -LiteralPath $Path -Encoding UTF8 -Value $Text -ErrorAction Stop
    }
    catch {
        throw (Get-SDLocalizedString -Key "TextReport.Export.SaveFailed" -Localization $Localization)
    }
    Write-Host (Get-SDLocalizedString -Key "TextReport.Export.SaveSucceeded" -Localization $Localization)
}

function Copy-SDTextReport {
    param (
        [PSCustomObject]$Diagnostic,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )

    try {
        $Text = Format-SDTextReport -Diagnostic $Diagnostic -Localization $Localization -ErrorAction Stop
    }
    catch {
        throw (Get-SDLocalizedString -Key "TextReport.Export.GenerationFailed" -Localization $Localization)
    }

    try {
        Set-Clipboard -Value $Text -ErrorAction Stop
    }
    catch {
        throw (Get-SDLocalizedString -Key "TextReport.Export.CopyFailed" -Localization $Localization)
    }
    Write-Host (Get-SDLocalizedString -Key "TextReport.Export.CopySucceeded" -Localization $Localization)
}