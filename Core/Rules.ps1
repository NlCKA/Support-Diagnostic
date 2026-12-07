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

function Test-SDGatewayRule {
    param (
        [string]$InterfaceName,
        [string]$InterfaceStatus,
        [string]$DefaultGateway,
        [nullable[bool]]$GatewayExpected        
    )
    $Status = "Unknown"
    $InterfaceMessage = "État de l'interface indéterminé"

    if ($InterfaceStatus -ne "Up") {
        $Status = "Skipped"
        $InterfaceMessage = "Contrôle ignoré : interface non active"
    } else {
        if (-not [string]::IsNullOrWhiteSpace($DefaultGateway)) {
            $Status = "OK"
            $InterfaceMessage = "Passerelle par défaut configurée"
        } else {
            if ($null -eq $GatewayExpected){
                $Status = "Unknown"
                $InterfaceMessage = "Nécessité d'une passerelle indéterminée"
            } elseif ($GatewayExpected) {
                $Status = "Warning"
                $InterfaceMessage = "Passerelle absente alors qu'elle est attendue"
            } else {
                $Status = "OK"
                $InterfaceMessage = "Aucune passerelle nécessaire sur cette interface"
            }
        }
    }
    $Results = [PSCustomObject]@{
        ID = "NETWORK_GATEWAY"
        Status = $Status
        Value = $DefaultGateway
        Target = "$InterfaceName"
        Message = $InterfaceMessage
    }
    $Results
}

function Test-SDDefaultRouteRule {
    param (
        [string]$InterfaceName,
        [string]$InterfaceStatus,
        [string]$DefaultGateway,
        [nullable[bool]]$HasDefaultRoute
    )

    $Status = "Unknown"
    $InterfaceMessage = "Status de la passerelle et de l'interface inconnue"

    if ($InterfaceStatus -ne "Up") {
        $Status = "Skipped"
        $InterfaceMessage = "Contrôle ignoré : interface non active"
    } elseif ($null -eq $HasDefaultRoute) {
        $Status = "Unknown"
        $InterfaceMessage = "Impossible de déterminer la présence d'une route par défaut"
    } elseif (-not [string]::IsNullOrWhiteSpace($DefaultGateway)) {
        if ($HasDefaultRoute) {
            $Status = "OK"
            $InterfaceMessage = "Passerelle configurée et route par défaut présente"
        } else {
            $Status = "Warning"
            $InterfaceMessage = "Passerelle configurée, mais aucune route par défaut détectée"       
        }
    } else {
        if ($HasDefaultRoute) {
            $Status = "Info"
            $InterfaceMessage = "Route par défaut présente sans passerelle classique"
        } else {
            $Status = "Info"
            $InterfaceMessage = "Aucune route par défaut ni passerelle configurée"
        }
    }

    $Results = [PSCustomObject]@{
        ID = "NETWORK_DEFAULT_ROUTE"
        Status = $Status
        Value = $DefaultGateway
        Target = "$InterfaceName"
        HasDefaultRoute = $HasDefaultRoute
        Message = $InterfaceMessage
    }
    $Results

}

function Test-SDServiceRule {
    param (
        [PSCustomObject]$Service
    )
    $Status = "Unknown"
    $Message = "État du service indéterminé ou non pris en charge"
    
    if ($Service.ServiceExists -eq $false) {
        $Message = "Service absent du système"
        $Status = "Info"
    } elseif ($Service.ServiceExists -eq $true) {
        if ($Service.ServiceState -eq 'Start Pending') {
                $Message = "Service en cours de démarrage"
                $Status = "Info"
        } elseif ($Service.ServiceState -eq 'Stop Pending') {
            $Message = "Service en cours d'arrêt"
            $Status = "Info"
        } else {

            if ($Service.ServiceStartMode -eq 'Auto') {
                if ($Service.ServiceState -eq 'Running') {
                    $Message = "Service automatique en cours d'exécution"
                    $Status = "OK"
                } elseif ($Service.ServiceState -eq 'Stopped') {
                    $Message = "Service configuré en démarrage automatique mais arrêté"
                    $Status = "Warning"
                }
            } elseif ($Service.ServiceStartMode -eq 'Manual') {
                if ($Service.ServiceState -eq 'Running') {
                    $Message = "Service manuel en cours d'exécution"
                    $Status = "OK"
                } elseif ($Service.ServiceState -eq 'Stopped') {
                    $Message = "Arrêt normal pour un service manuel"
                    $Status = "OK"
                }
            } elseif ($Service.ServiceStartMode -eq 'Disabled') {
                if ($Service.ServiceState -eq 'Stopped') {
                    $Message = "Service désactivé"
                    $Status = "Info"
                }
            } 
        }
    }

    $Result = [PSCustomObject]@{
        ID = "SERVICE_STATE"
        Status = $Status
        Target = $Service.ServiceName
        Value = $Service.ServiceState
        Message = $Message
    }
    $Result
}

function Test-SDUnexpectedShutdownRule {
    param (
        [array]$Events
    )
    
    $WarnEvent = Get-SDThresholdEvent `
        -Events $Events `
        -EventsID @(41, 6008) `
        -EventsProvidersName @('Microsoft-Windows-Kernel-Power', 'EventLog') `
        -EventLogName 'System'

    $Status = if ($WarnEvent -gt 0) {
        "Warning"
        $Message = "Événements associés à des arrêts inattendus détectés"
    } else {
        "OK"
        $Message = "Aucun événement associé à un arrêt inattendu détecté"
    }
    
    $Result = [PSCustomObject]@{
            ID = "EVENT_UNEXPECTED_SHUTDOWN"
            Status = $Status
            Target = "Arrêts système"
            Value = $WarnEvent
            Unit = "événements"
            Message = $Message
        }
    $Result
}

function Test-SDHardwareEventRule {
    param (
        [array]$Events
    )

    $WarnEvent = Get-SDThresholdEvent `
        -Events $Events `
        -EventsID @(18, 20) `
        -EventsProvidersName @('Microsoft-Windows-WHEA-Logger', 'Microsoft-Windows-WHEA-Logger') `
        -EventLogName 'System'

    $Status = if ($WarnEvent -gt 0) {
        "Warning"
        $Message = "Événements associés à des erreurs matérielles détectés"
    } else {
        "OK"
        $Message = "Aucun événement associé à des erreurs matérielles détecté"
    }
    
    $Result = [PSCustomObject]@{
            ID = "EVENT_HARDWARE_ERROR"
            Status = $Status
            Target = "Matériel"
            Value = $WarnEvent
            Unit = "événements"
            Message = $Message
        }
    $Result
}
