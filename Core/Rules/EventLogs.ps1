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

function Test-SDApplicationCrashRule {
    param (
        [array]$Events
    )

    $WarnEvent = Get-SDThresholdEvent `
        -Events $Events `
        -EventsID @(1000, 1002) `
        -EventsProvidersName @('Application Error', 'Application Hang') `
        -EventLogName 'Application'

    $Status = if ($WarnEvent -gt 0) {
        "Warning"
        $Message = "Événements associés à des plantages ou blocages applicatifs détectés"
    } else {
        "OK"
        $Message = "Aucun événement associé à un incident applicatif détecté"
    }   
    $Result = [PSCustomObject]@{
            ID = "EVENT_APPLICATION_CRASH"
            Status = $Status
            Target = "Applications"
            Value = $WarnEvent
            Unit = "événements"
            Message = $Message
        }
    $Result
    
}

function Test-SDRecurringEventRule {
    param (
        [array]$Events,
        [int]$Threshold = 5
    )

    $GroupedEvents = $Events | Group-Object -Property EventID, EventProvider, EventLogName

    $RecurringEvents = @($GroupedEvents | Where-Object { $_.Count -ge $Threshold }).Count

    if ($RecurringEvents -gt 0){
        $Status = "Warning"
        $Message = "Des erreurs récurrentes ont été détectées"
    } else {
        $Status = "OK"
        $Message = "Aucune erreur récurrente détectée"
    }

    $Result = [PSCustomObject]@{
        ID = "EVENT_RECURRING_ERROR"
        Status = $Status
        Target = "Erreurs récurrentes"
        Value = $RecurringEvents
        Unit = "groupes"
        Threshold = $Threshold
        Message = $Message
    }
    $Result
}

$MockRecurringEvents = @(
    1..6 | ForEach-Object {
        [PSCustomObject]@{
            EventID = 1000
            EventProvider = "Application Error"
            EventLogName = "Application"
        }
    }

    1..5 | ForEach-Object {
        [PSCustomObject]@{
            EventID = 7
            EventProvider = "disk"
            EventLogName = "System"
        }
    }

    1..3 | ForEach-Object {
        [PSCustomObject]@{
            EventID = 18
            EventProvider = "Microsoft-Windows-WHEA-Logger"
            EventLogName = "System"
        }
    }
)

Test-SDRecurringEventRule -Events $MockRecurringEvents 