function Test-SDAPIPARule {
    param (
        [string]$Value,
        [string]$InterfaceName,
        [string]$InterfaceStatus
    )

    $Status = "Unknown"
    $InterfaceMessage = "Adresse IP invalide ou absente"
    $MessageKey = "Rules.Network.APIPA.InvalidAddress"
    $parsedIp = $null

    if ($InterfaceStatus -in @("Disconnected", "Disabled", "Down", "Not Present")) {
        $Status = "Skipped"
        $InterfaceMessage = "Contrôle ignoré : interface non active"
        $MessageKey = "Rules.Network.Common.InactiveInterface"
    } elseif ($InterfaceStatus -eq "Up") {
        if (-not [string]::IsNullOrWhiteSpace($Value) -and [System.Net.IPAddress]::TryParse($Value, [ref]$parsedIp)) {
            if ($parsedIp.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork) {
                $Bytes = $parsedIp.GetAddressBytes()
                $isApipa = ($bytes[0] -eq 169 -and $bytes[1] -eq 254) 
    
                if ($isApipa) {
                    $Status = "Warning"
                    $InterfaceMessage = "Adresse APIPA détectée"
                    $MessageKey = "Rules.Network.APIPA.Detected"
                } else {
                    $Status = "OK"
                    $InterfaceMessage = "Adresse IPv4 non APIPA"
                    $MessageKey = "Rules.Network.APIPA.NotDetected"
                }
            } else {
                $Status = "Unknown"
                $InterfaceMessage = "Adresse fournie non IPv4"
                $MessageKey = "Rules.Network.APIPA.NotIPv4"
            }
        }
    } else {
        $Status = "Unknown"
        $InterfaceMessage = "Impossible de déterminer l'état de l'interface réseau"
        $MessageKey = "Rules.Network.Common.UnknownInterfaceStatus"
    }

    return New-SDAnalysisResult `
        -ID "NETWORK_APIPA" `
        -Status $Status `
        -Target $InterfaceName `
        -Message $InterfaceMessage `
        -MessageKey $MessageKey `
        -Value $Value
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
    $MessageKey = "Rules.Network.Gateway.UnknownInterfaceStatus"

    if ($InterfaceStatus -in @("Disconnected", "Disabled", "Down", "Not Present")) {
        $Status = "Skipped"
        $InterfaceMessage = "Contrôle ignoré : interface non active"
        $MessageKey = "Rules.Network.Common.InactiveInterface"
    } elseif ($InterfaceStatus -eq "Up") {
        if (-not [string]::IsNullOrWhiteSpace($DefaultGateway)) {
            $Status = "OK"
            $InterfaceMessage = "Passerelle par défaut configurée"
            $MessageKey = "Rules.Network.Gateway.Configured"
        } else {
            if ($null -eq $GatewayExpected){
                $Status = "Unknown"
                $InterfaceMessage = "Nécessité d'une passerelle indéterminée"
                $MessageKey = "Rules.Network.Gateway.UnknownRequirement"
            } elseif ($GatewayExpected) {
                $Status = "Warning"
                $InterfaceMessage = "Passerelle absente alors qu'elle est attendue"
                $MessageKey = "Rules.Network.Gateway.Missing"
            } else {
                $Status = "OK"
                $InterfaceMessage = "Aucune passerelle nécessaire sur cette interface"
                $MessageKey = "Rules.Network.Gateway.NotRequired"
            }
        }
    }

    return New-SDAnalysisResult `
        -ID "NETWORK_GATEWAY" `
        -Status $Status `
        -Target $InterfaceName `
        -Message $InterfaceMessage `
        -MessageKey $MessageKey `
        -Value $DefaultGateway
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
    $MessageKey = "Rules.Network.DefaultRoute.UnknownStatus"

    if ($InterfaceStatus -in @("Disconnected", "Disabled", "Down", "Not Present")) {
        $Status = "Skipped"
        $InterfaceMessage = "Contrôle ignoré : interface non active"
        $MessageKey = "Rules.Network.Common.InactiveInterface"
    } elseif ($InterfaceStatus -ne "Up") {
        $Status = "Unknown"
        $InterfaceMessage = "Impossible de déterminer l'état de l'interface réseau"
        $MessageKey = "Rules.Network.Common.UnknownInterfaceStatus"
    } elseif ($null -eq $HasDefaultRoute) {
        $Status = "Unknown"
        $InterfaceMessage = "Impossible de déterminer la présence d'une route par défaut"
        $MessageKey = "Rules.Network.DefaultRoute.UnknownPresence"
    } elseif (-not [string]::IsNullOrWhiteSpace($DefaultGateway)) {
        if ($HasDefaultRoute) {
            $Status = "OK"
            $InterfaceMessage = "Passerelle configurée et route par défaut présente"
            $MessageKey = "Rules.Network.DefaultRoute.Configured"
        } else {
            $Status = "Warning"
            $InterfaceMessage = "Passerelle configurée, mais aucune route par défaut détectée"    
            $MessageKey = "Rules.Network.DefaultRoute.Missing"   
        }
    } else {
        if ($HasDefaultRoute) {
            $Status = "Info"
            $InterfaceMessage = "Route par défaut présente sans passerelle classique"
            $MessageKey = "Rules.Network.DefaultRoute.WithoutGateway"
        } else {
            $Status = "Info"
            $InterfaceMessage = "Aucune route par défaut ni passerelle configurée"
            $MessageKey = "Rules.Network.DefaultRoute.NotConfigured"
        }
    }

    return New-SDAnalysisResult `
        -ID "NETWORK_DEFAULT_ROUTE" `
        -Status $Status `
        -Target $InterfaceName `
        -Message $InterfaceMessage `
        -MessageKey $MessageKey `
        -Value $DefaultGateway `
        -AdditionalProperties @{
            HasDefaultRoute = $HasDefaultRoute
        }
}