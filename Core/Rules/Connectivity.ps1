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
    elseif ($Result.ResolutionSucceeded -eq $false) {
        $Status = "Warning"
        $Message = "Impossible de résoudre le nom de domaine"
        $Value = $null
    }
    else {
        $Status = "Unknown"
        $Message = "Impossible de déterminer le résultat du test DNS"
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
            Test-SDICMPLatencyRule `
                -Result $Gateway `
                -ID "CONNECTIVITY_GATEWAY_LATENCY" `
                -Target $Gateway.InterfaceName
        }
    }

    Test-SDICMPConnectivityRule `
        -Result $InternetConnectivity `
        -ID "CONNECTIVITY_INTERNET" `
        -Target "Internet"
    Test-SDICMPLatencyRule `
        -Result $InternetConnectivity `
        -ID "CONNECTIVITY_INTERNET_LATENCY" `
        -Target "Internet"

    Test-SDDNSConnectivityRule -Result $DNSConnectivity
}

function Test-SDICMPLatencyRule {
    param (
        [PSCustomObject]$Result,
        [string]$ID,
        [string]$Target,
        [double]$WarningThreshold = 150,
        [double]$ErrorThreshold = 500
    )
    if (
    $WarningThreshold -lt 0 -or
    $ErrorThreshold -le $WarningThreshold -or
    [double]::IsNaN($WarningThreshold) -or
    [double]::IsNaN($ErrorThreshold) -or
    [double]::IsInfinity($WarningThreshold) -or
    [double]::IsInfinity($ErrorThreshold)
    ) {
        throw "Configuration des seuils de latence ICMP invalide."
    }
    
    $Status = "Unknown"
    $Message = "Impossible de mesurer le temps de réponse ICMP"

    if ($null -eq $Result -or $Result.CollectionSucceeded -ne $true) {
        $Status = "Unknown"
        $Message = "Impossible de mesurer le temps de réponse ICMP"
    } elseif ($Result.Reachable -eq $false) {
        $Status = "Skipped"
        $Message = "Contrôle ignoré : la destination ne répond pas"
    } elseif (
                $Result.Reachable -ne $true -or
                $null -eq $Result.AverageResponseTime -or
                ($Result.AverageResponseTime -isnot [int] -and
                $Result.AverageResponseTime -isnot [long] -and
                $Result.AverageResponseTime -isnot [double]) -or
                [double]::IsNaN($Result.AverageResponseTime) -or
                [double]::IsInfinity($Result.AverageResponseTime) -or
                $Result.AverageResponseTime -lt 0
            ) {
        $Status = "Unknown"
        $Message = "Impossible de mesurer le temps de réponse ICMP"
    } elseif ($Result.AverageResponseTime -lt $WarningThreshold){
        $Status = "OK"
        $Message = "Temps de réponse ICMP normal"
    } elseif ($Result.AverageResponseTime -lt $ErrorThreshold) {
        $Status = "Warning"
        $Message = "Temps de réponse ICMP élevé"
    } elseif ($Result.AverageResponseTime -ge $ErrorThreshold) {
        $Status = "Error"
        $Message = "Temps de réponse ICMP critique"
    } 
    [PSCustomObject]@{
        ID = $ID
        Status = $Status
        Target = $Target
        Message = $Message
        Value = $Result.AverageResponseTime
        Unit = "ms"
        WarningThreshold = $WarningThreshold
        ErrorThreshold = $ErrorThreshold
    }
}