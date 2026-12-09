function Export-SDJsonReport {
    param (
        [Parameter(Mandatory = $true)][PSCustomObject]$Diagnostic,
        [Parameter(Mandatory = $true)][string]$Path
    )
    $JsonText = $null
    try {
        $JsonText = $Diagnostic | ConvertTo-Json -Depth 10 -ErrorAction Stop
    }
    catch {
        throw "Impossible de convertir les données de diagnostic au format JSON"
    }

    if (-not [string]::IsNullOrWhiteSpace($JsonText)) {
        try {
            Set-Content -LiteralPath $Path -Encoding UTF8 -Value $JsonText -ErrorAction Stop
        }
        catch {
            throw "Impossible d'enregistrer le rapport JSON"
        }
    } else {
        throw "Les données JSON générées sont vides"
    } 

}


$Diagnostic = Invoke-SDDiagnostic

Export-SDJsonReport -Diagnostic $Diagnostic -Path ".\diagnostic.json"