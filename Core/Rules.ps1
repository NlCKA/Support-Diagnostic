function Test-SDStorageRule {
    param (
        [nullable[double]]$Value,
        [string]$VolumeLetter,
        [double]$WarningThreshold = 20,
        [double]$ErrorThreshold = 10
    )
    $SpacePercentStatus = "Unknown"
    $SpaceStatusMessage = "Impossible de determiner le status du disque"

    if (0 -le $ErrorThreshold -and $ErrorThreshold -lt $WarningThreshold -and $WarningThreshold -le 100) {
        if ($null -ne $Value) {
            if (0 -le $Value -and $Value -le 100 ) {
                if ($Value -ge $WarningThreshold) {
                    $SpacePercentStatus = "OK"
                    $SpaceStatusMessage = "Espace disque disponible suffisant"
                } elseif ($Value -ge $ErrorThreshold) {
                    $SpacePercentStatus = "Warning"
                    $SpaceStatusMessage = "Espace disque disponible faible"
                } else {
                    $SpacePercentStatus = "Error"
                    $SpaceStatusMessage = "Espace disque disponible critique"
                }
            }
        }
    } else {
        throw "Configuration des seuils invalide."
    }

    $StorageReturn = [PSCustomObject]@{
        ID = "STORAGE_FREE_SPACE"
        Status = $SpacePercentStatus
        Volume = $VolumeLetter
        Value = $Value
        Target = "${VolumeLetter}:"
        Unit = "%"
        WarningThreshold = $WarningThreshold
        ErrorThreshold = $ErrorThreshold
        Message = $SpaceStatusMessage
    }

    $StorageReturn
} 