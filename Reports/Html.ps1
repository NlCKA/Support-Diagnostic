function Export-SDHtmlReport {
    param (
        [Parameter(Mandatory=$true)]
        [PSCustomObject]$Diagnostic,

        [Parameter(Mandatory=$true)]
        [string]$Path,
        [switch]$Open

    )

    try {
        $Html = Format-SDHtmlReport -Diagnostic $Diagnostic -ErrorAction Stop
        $Html | Set-Content -Encoding UTF8 -Path $Path -ErrorAction Stop
    }
    catch {
        throw "Impossible d'exporter le rapport HTML : $($_.Exception.Message)"
    }

    if ($Open) {
        Invoke-Item -LiteralPath $Path
    }
}
