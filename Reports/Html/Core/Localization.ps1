function Resolve-SDHtmlTranslations {
    param (
        [parameter(Mandatory=$true)]
        [string]$Html,

        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $Pattern = '\{\{L:([A-Za-z0-9_.]+)\}\}'

    $MatchesFound = [regex]::Matches($Html, $Pattern)

    foreach ($Match in $MatchesFound) {
        $Translation = Get-SDLocalizedString -Key $Match.Groups[1].Value -Localization $Localization
        $Translation = [System.Net.WebUtility]::HtmlEncode($Translation)
        $Html = $Html.Replace(
            $Match.Value,
            $Translation
        )
    }
    return $Html
}