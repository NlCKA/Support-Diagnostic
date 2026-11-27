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

function Test-SDAPIPARule {
    param (
        [string]$Value,
        [string]$InterfaceName,
        [string]$InterfaceStatus
    )

    $Status = "Unknown"
    $InterfaceMessage = "Adresse IP invalide ou absente"
    $parsedIp = $null

    if ($InterfaceStatus -ne "Up") {
        $Status = "Skipped"
        $InterfaceMessage = "Contrôle ignoré : interface non active"
    } else {
        if (-not [string]::IsNullOrWhiteSpace($Value) -and [System.Net.IPAddress]::TryParse($Value, [ref]$parsedIp)) {
            if ($parsedIp.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork) {
                $Bytes = $parsedIp.GetAddressBytes()
                $isApipa = ($bytes[0] -eq 169 -and $bytes[1] -eq 254) 
    
                if ($isApipa) {
                    $Status = "Warning"
                    $InterfaceMessage = "Adresse APIPA détectée"
                } else {
                    $Status = "OK"
                    $InterfaceMessage = "Adresse IPv4 non APIPA"
                }
            } else {
                $Status = "Unknown"
                $InterfaceMessage = "Adresse fournie non IPv4"
            }
        }
    }

    $Results = [PSCustomObject]@{
        ID = "NETWORK_APIPA"
        Status = $Status
        Value = $Value
        Target = "$InterfaceName"
        Message = $InterfaceMessage
    }
    $Results
}


Test-SDAPIPARule `
    -Value "169.254.12.45" `
    -InterfaceName "Ethernet 2" `
    -InterfaceStatus "Up"