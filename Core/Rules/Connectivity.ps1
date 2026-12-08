function Test-SDICMPConnectivityRule {
    param (
        [PSCustomObject]$Result,
        [string]$ID,
        [string]$Target
    )

    $Status = "Unknown"
    $Message = "Impossible d'effectuer le test ICMP"

    if ($Result.CollectionSucceeded -eq $true) {
        if ($Result.Reachable -eq $false) {
            $Status = "Warning"
            $Message = "La destination ne répond pas aux requêtes ICMP"
        }
        elseif ($Result.PacketLossPercentage -gt 0) {
            $Status = "Warning"
            $Message = "Une perte de paquets a été détectée"
        }
        elseif ($Result.Reachable -eq $true) {
            $Status = "OK"
            $Message = "La destination répond correctement"
        }
    }

    [PSCustomObject]@{
        ID      = $ID
        Status  = $Status
        Target  = $Target
        Message = $Message
        Value   = $Result.PacketLossPercentage
        Unit    = "%"
    }
}


function Test-SDDNSConnectivityRule {
    param (
        [PSCustomObject]$Result
    )

    if ($Result.ResolutionSucceeded -eq $true) {
        $Status = "OK"
        $Message = "La résolution DNS fonctionne correctement"
        $Value = $Result.ResolutionTime
    }
    else {
        $Status = "Warning"
        $Message = "Impossible de résoudre le nom de domaine"
        $Value = $null
    }

    [PSCustomObject]@{
        ID      = "CONNECTIVITY_DNS"
        Status  = $Status
        Target  = "DNS"
        Message = $Message
        Value   = $Value
        Unit    = "ms"
    }
}


function Invoke-SDConnectivityAnalysis {
    param (
        [array]$GatewayConnectivity,
        [PSCustomObject]$InternetConnectivity,
        [PSCustomObject]$DNSConnectivity
    )

    if ($GatewayConnectivity.Count -eq 0) {
        [PSCustomObject]@{
            ID      = "CONNECTIVITY_GATEWAY"
            Status  = "Unknown"
            Target  = "Passerelle"
            Message = "Aucune passerelle éligible au test"
            Value   = $null
            Unit    = $null
        }
    }
    else {
        foreach ($Gateway in $GatewayConnectivity) {
            Test-SDICMPConnectivityRule `
                -Result $Gateway `
                -ID "CONNECTIVITY_GATEWAY" `
                -Target $Gateway.InterfaceName
        }
    }

    Test-SDICMPConnectivityRule `
        -Result $InternetConnectivity `
        -ID "CONNECTIVITY_INTERNET" `
        -Target "Internet"

    Test-SDDNSConnectivityRule -Result $DNSConnectivity
}