function Test-SDStorageRule {
    param (
        [nullable[double]]$Value,
        [string]$VolumeLetter,
        [double]$WarningThreshold = 20,
        [double]$ErrorThreshold = 10
    )

    $SpacePercentStatus = Get-SDThresholdStatus `
        -Value $Value `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold `
        -Direction "LowerIsWorse"

    switch ($SpacePercentStatus) {
        "OK" { $SpaceStatusMessage = "Espace disque disponible suffisant" }
        "Warning" { $SpaceStatusMessage = "Espace disque disponible faible" }
        "Error" { $SpaceStatusMessage = "Espace disque disponible critique" }
        Default { $SpaceStatusMessage = "Impossible de déterminer le statut du disque" }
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

function Test-SDMemoryRule {
    param (
        [nullable[double]]$Value,
        [double]$WarningThreshold = 80,
        [double]$ErrorThreshold = 90
    )
    $UsedPercentStatus = Get-SDThresholdStatus `
        -Value $Value `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold `
        -Direction "HigherIsWorse"

    switch ($UsedPercentStatus) {
        "OK" { $MemoryStatusMessage = "Utilisation de la mémoire normale" }
        "Warning" { $MemoryStatusMessage = "Utilisation de la mémoire élevée" }
        "Error" { $MemoryStatusMessage = "Utilisation de la mémoire critique" }
        "Unknown" { $MemoryStatusMessage = "Impossible de déterminer l'utilisation de la mémoire" }
        Default { $MemoryStatusMessage = "Impossible de déterminer le statut de la mémoire" }
    }

    $MemoryReturn = [PSCustomObject]@{
        ID = "MEMORY_USED"
        Status = $UsedPercentStatus
        Value = $Value
        Target = "RAM"
        Unit = "%"
        WarningThreshold = $WarningThreshold
        ErrorThreshold = $ErrorThreshold
        Message = $MemoryStatusMessage
    }
    $MemoryReturn
}