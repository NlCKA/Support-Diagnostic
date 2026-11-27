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

function Test-SDStorageRule {
    param (
        [nullable[double]]$Value,
        [string]$VolumeLetter,
        [double]$WarningThreshold = 20,
        [double]$ErrorThreshold = 10
    )
    $SpacePercentStatus = $SpacePercentStatus = Get-SDThresholdStatus `
        -Value $Value `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold `
        -Direction "LowerIsWorse"

    switch ($SpacePercentStatus) {
        "OK" { $SpaceStatusMessage = "Espace disque disponible suffisant" }
        "Warning" { $SpaceStatusMessage = "Espace disque disponible faible" }
        "Error" { $SpaceStatusMessage = "Espace disque disponible critique" }
        Default { $SpaceStatusMessage = "Impossible de determiner le status du disque" }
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


# Stockage
Get-SDThresholdStatus -Value 15 -WarningThreshold 20 -ErrorThreshold 10 -Direction "LowerIsWorse"

# Mémoire
Get-SDThresholdStatus -Value 80 -WarningThreshold 80 -ErrorThreshold 90 -Direction "HigherIsWorse"

Get-SDThresholdStatus -Value 90 -WarningThreshold 80 -ErrorThreshold 90 -Direction "HigherIsWorse"

# Donnée indisponible
Get-SDThresholdStatus -Value $null -WarningThreshold 80 -ErrorThreshold 90 -Direction "HigherIsWorse"