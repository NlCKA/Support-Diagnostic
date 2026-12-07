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

function Test-SDStorageEventRule {
    param (
        [array]$Events
    )
    $WarnEvent = Get-SDThresholdEvent `
        -Events $Events `
        -EventsID @(7, 51, 55) `
        -EventsProvidersName @('disk', 'disk', 'Ntfs') `
        -EventLogName 'System'

    $Status = if ($WarnEvent -gt 0) {
        "Warning"
        $Message = "Événements associés à des erreurs de stockage détectés"
    } else {
        "OK"
        $Message = "Aucun événement associé à des erreurs de stockage détecté"
    }   
    $Result = [PSCustomObject]@{
            ID = "EVENT_STORAGE_ERROR"
            Status = $Status
            Target = "Stockage"
            Value = $WarnEvent
            Unit = "événements"
            Message = $Message
        }
    $Result
}

$Tets = @(
    [PSCustomObject]@{
        EventID = 7
        EventProvider = "disk"
        EventLogName = "System"
    }
    [PSCustomObject]@{
        EventID = 51
        EventProvider = "disk"
        EventLogName = "System"
    }
    [PSCustomObject]@{
        EventID = 55
        EventProvider = "Ntfs"
        EventLogName = "System"
    }
    [PSCustomObject]@{
        EventID = 7
        EventProvider = "ExampleProvider"
        EventLogName = "System"
    }
    [PSCustomObject]@{
        EventID = 55
        EventProvider = "disk"
        EventLogName = "System"
    }
    [PSCustomObject]@{
        EventID = 41
        EventProvider = "Microsoft-Windows-Kernel-Power"
        EventLogName = "System"
    }
)

Test-SDStorageEventRule -Events $Tets
