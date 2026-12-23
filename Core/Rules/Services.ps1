function Test-SDServiceRule {
    param (
        [PSCustomObject]$Service
    )
    $Status = "Unknown"
    $Message = "État du service indéterminé ou non pris en charge"
    $MessageKey = "Rules.Services.UnknownState"
    
    if ($Service.ServiceExists -eq $false) {
        $Message = "Service absent du système"
        $MessageKey = "Rules.Services.NotFound"
        $Status = "Info"
    } elseif ($Service.ServiceExists -eq $true) {
        if ($Service.ServiceState -eq 'Start Pending') {
                $Message = "Service en cours de démarrage"
                $MessageKey = "Rules.Services.StartPending"
                $Status = "Info"
        } elseif ($Service.ServiceState -eq 'Stop Pending') {
            $Message = "Service en cours d'arrêt"
            $MessageKey = "Rules.Services.StopPending"
            $Status = "Info"
        } else {

            if ($Service.ServiceStartMode -eq 'Auto') {
                if ($Service.ServiceState -eq 'Running') {
                    $Message = "Service automatique en cours d'exécution"
                    $MessageKey = "Rules.Services.AutoRunning"
                    $Status = "OK"
                } elseif ($Service.ServiceState -eq 'Stopped') {
                    $Message = "Service configuré en démarrage automatique mais arrêté"
                    $MessageKey = "Rules.Services.AutoStopped"
                    $Status = "Warning"
                }
            } elseif ($Service.ServiceStartMode -eq 'Manual') {
                if ($Service.ServiceState -eq 'Running') {
                    $Message = "Service manuel en cours d'exécution"
                    $MessageKey = "Rules.Services.ManualRunning"
                    $Status = "OK"
                } elseif ($Service.ServiceState -eq 'Stopped') {
                    $Message = "Arrêt normal pour un service manuel"
                    $MessageKey = "Rules.Services.ManualStopped"
                    $Status = "OK"
                }
            } elseif ($Service.ServiceStartMode -eq 'Disabled') {
                if ($Service.ServiceState -eq 'Stopped') {
                    $Message = "Service désactivé"
                    $MessageKey = "Rules.Services.Disabled"
                    $Status = "Info"
                }
            } 
        }
    }

    return New-SDAnalysisResult `
        -ID "SERVICE_STATE" `
        -Status $Status `
        -Target $Service.ServiceName `
        -Message $Message `
        -MessageKey $MessageKey `
        -Value $Service.ServiceState
}