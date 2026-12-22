function Export-SDTextReport {
    param (
        [parameter(Mandatory=$true)][PSCustomObject]$Diagnostic,
        [parameter(Mandatory=$true)][string]$Path
    )
    try {
        $Text = Format-SDTextReport -Diagnostic $Diagnostic -ErrorAction Stop
    }
    catch {
        throw "Impossible de générer le rapport texte"
    }

    try {
        Set-Content -LiteralPath $Path -Encoding UTF8 -Value $Text -ErrorAction Stop
    }
    catch {
        throw "Impossible d'enregistrer le rapport TXT"
    }
    Write-Host "Rapport TXT enregistré avec succès"
}

function Copy-SDTextReport {
    param (
        [PSCustomObject]$Diagnostic
    )

    try {
        $Text = Format-SDTextReport -Diagnostic $Diagnostic -ErrorAction Stop
    }
    catch {
        throw "Impossible de générer le rapport texte"
    }

    try {
        Set-Clipboard -Value $Text -ErrorAction Stop
    }
    catch {
        throw "Impossible de copier le rapport dans le presse-papiers"
    }
    Write-Host "Rapport copié dans le presse-papiers"
}