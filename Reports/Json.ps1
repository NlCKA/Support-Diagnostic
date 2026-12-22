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
            $Content = Set-Content -LiteralPath $Path -Encoding UTF8 -Value $JsonText -ErrorAction Stop
        }
        catch {
            throw "Impossible d'enregistrer le rapport JSON"
        }
    } else {
        throw "Les données JSON générées sont vides"
    } 
    $Content
}

function Import-SDJsonReport {
    param (
        [Parameter(Mandatory = $true)][string]$Path
    )

    try {
        $Content = Get-Content -Raw -LiteralPath $Path -Encoding UTF8 -ErrorAction Stop
    }
    catch {
        throw "Impossible de lire le fichier de diagnostic"
    }
    try {
        $DeserializedContent = $Content | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw "	Impossible de restaurer les données de diagnostic depuis le fichier JSON"
    }

    $DeserializedContent.System.UpTime = if ($null -ne $DeserializedContent.System.UpTime) {
        [timespan]::FromTicks($DeserializedContent.System.UpTime.Ticks)
    }
    $DeserializedContent.Duration = if ($null -ne $DeserializedContent.Duration) {
        [timespan]::FromTicks($DeserializedContent.Duration.Ticks)
    }
    $DeserializedContent
}



