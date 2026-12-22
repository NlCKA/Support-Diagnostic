function Test-SDAPIPARule {
    param (
        [string]$Value,
        [string]$InterfaceName,
        [string]$InterfaceStatus
    )

    $Status = "Unknown"
    $InterfaceMessage = "Adresse IP invalide ou absente"
    $parsedIp = $null

    if ($InterfaceStatus -in @("Disconnected", "Disabled", "Down", "Not Present")) {
        $Status = "Skipped"
        $InterfaceMessage = "Contrôle ignoré : interface non active"
    } elseif ($InterfaceStatus -eq "Up") {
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
    } else {
        $Status = "Unknown"
        $InterfaceMessage = "Impossible de déterminer l'état de l'interface réseau"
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

    if ($InterfaceStatus -in @("Disconnected", "Disabled", "Down", "Not Present")) {
        $Status = "Skipped"
        $InterfaceMessage = "Contrôle ignoré : interface non active"
    } elseif ($InterfaceStatus -eq "Up") {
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

    if ($InterfaceStatus -in @("Disconnected", "Disabled", "Down", "Not Present")) {
        $Status = "Skipped"
        $InterfaceMessage = "Contrôle ignoré : interface non active"
    } elseif ($InterfaceStatus -ne "Up") {
        $Status = "Unknown"
        $InterfaceMessage = "Impossible de déterminer l'état de l'interface réseau"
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