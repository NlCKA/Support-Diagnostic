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
        $MessageKey = "Rules.EventLogs.UnexpectedShutdown.Detected"
    } else {
        "OK"
        $Message = "Aucun événement associé à un arrêt inattendu détecté"
        $MessageKey = "Rules.EventLogs.UnexpectedShutdown.NotDetected"
    }
    
    return New-SDAnalysisResult `
        -ID "EVENT_UNEXPECTED_SHUTDOWN" `
        -Status $Status `
        -Target "Arrêts système" `
        -TargetKey "Rules.EventLogs.UnexpectedShutdown.Target" `
        -Message $Message `
        -MessageKey $MessageKey `
        -Value $WarnEvent `
        -Unit "événements"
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
        $MessageKey = "Rules.EventLogs.HardwareError.Detected"
    } else {
        "OK"
        $Message = "Aucun événement associé à des erreurs matérielles détecté"
        $MessageKey = "Rules.EventLogs.HardwareError.NotDetected"
    }
    
    return New-SDAnalysisResult `
        -ID "EVENT_HARDWARE_ERROR" `
        -Status $Status `
        -Target "Matériel" `
        -TargetKey "Rules.EventLogs.HardwareError.Target" `
        -Message $Message `
        -MessageKey $MessageKey `
        -Value $WarnEvent `
        -Unit "événements"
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
        $MessageKey = "Rules.EventLogs.StorageError.Detected"
    } else {
        "OK"
        $Message = "Aucun événement associé à des erreurs de stockage détecté"
        $MessageKey = "Rules.EventLogs.StorageError.NotDetected"
    }   
    return New-SDAnalysisResult `
        -ID "EVENT_STORAGE_ERROR" `
        -Status $Status `
        -Target "Stockage" `
        -TargetKey "Rules.EventLogs.StorageError.Target" `
        -Message $Message `
        -MessageKey $MessageKey `
        -Value $WarnEvent `
        -Unit "événements"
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
        $MessageKey = "Rules.EventLogs.ApplicationCrash.Detected"
    } else {
        "OK"
        $Message = "Aucun événement associé à un incident applicatif détecté"
        $MessageKey = "Rules.EventLogs.ApplicationCrash.NotDetected"
    }   
    return New-SDAnalysisResult `
        -ID "EVENT_APPLICATION_CRASH" `
        -Status $Status `
        -Target "Applications" `
        -TargetKey "Rules.EventLogs.ApplicationCrash.Target" `
        -Message $Message `
        -MessageKey $MessageKey `
        -Value $WarnEvent `
        -Unit "événements"
    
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
        $MessageKey = "Rules.EventLogs.RecurringError.Detected"
    } else {
        $Status = "OK"
        $Message = "Aucune erreur récurrente détectée"
        $MessageKey = "Rules.EventLogs.RecurringError.NotDetected"
    }

    return New-SDAnalysisResult `
        -ID "EVENT_RECURRING_ERROR" `
        -Status $Status `
        -Target "Erreurs récurrentes" `
        -TargetKey "Rules.EventLogs.RecurringError.Target" `
        -Message $Message `
        -MessageKey $MessageKey `
        -Value $RecurringEvents `
        -Unit "groupes" `
        -AdditionalProperties @{
            Threshold = $Threshold
        }
}