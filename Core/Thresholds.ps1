function Get-SDThresholdStatus {
    param (
        [nullable[double]]$Value,
        [double]$WarningThreshold,
        [double]$ErrorThreshold,
        [ValidateSet("LowerIsWorse", "HigherIsWorse")][string]$Direction
    )
    $ThresholdStatus  = "Unknown"

    if ($Direction -eq "LowerIsWorse") {
        $Condition = 0 -le $ErrorThreshold -and $ErrorThreshold -lt $WarningThreshold -and $WarningThreshold -le 100
    } else {
        $Condition = 0 -le $WarningThreshold -and $WarningThreshold -lt  $ErrorThreshold -and $ErrorThreshold -le 100
    }

    if (-not $Condition) { 
        throw "Configuration des seuils invalide pour la direction '$Direction'."
    }

    
    if ($null -ne $Value -and $Value -ge 0 -and $Value -le 100) {
        if ($Direction -eq "LowerIsWorse") {
            if ($Value -ge $WarningThreshold) {
                $ThresholdStatus  = "OK"
            } elseif ($Value -ge $ErrorThreshold) {
                $ThresholdStatus  = "Warning"
            } else {
                $ThresholdStatus  = "Error"
            }
        } else {
            if ($Value -ge $ErrorThreshold) {
                $ThresholdStatus  = "Error"
            } elseif ($Value -ge $WarningThreshold) {
                $ThresholdStatus  = "Warning"
            } else {
                $ThresholdStatus  = "OK"
            }
        }
    }
    return $ThresholdStatus 
}

function Get-SDThresholdEvent {
    param (
        [array]$Events,
        [int[]]$EventsID,
        [string[]]$EventsProvidersName,
        [string]$EventLogName
    )
    if ($EventsID.Count -ne $EventsProvidersName.Count) {
        throw "Le nombre d'identifiants d'événements doit correspondre au nombre de fournisseurs."
    }

    $WarnEvent = 0
    foreach ($Log in $Events) {
        for ($i = 0; $i -lt $EventsID.Count; $i++) {
            if ($Log.EventLogName -eq $EventLogName -and (
                $Log.EventID -eq $EventsID[$i] -and $Log.EventProvider -eq $EventsProvidersName[$i]
            )){
                $WarnEvent += 1
                break
            }
        }
    }

    return $WarnEvent
}