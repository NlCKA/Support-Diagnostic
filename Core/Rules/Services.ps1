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