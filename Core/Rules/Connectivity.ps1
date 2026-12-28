function Test-SDICMPConnectivityRule {
    param (
        [PSCustomObject]$Result,
        [string]$ID,
        [string]$Target
    )

    $Status = "Unknown"
    $Message = "Impossible d'effectuer le test ICMP"
    $MessageKey = "Rules.Connectivity.ICMP.TestFailed"

    if ($Result.CollectionSucceeded -eq $true) {
        if ($Result.Reachable -eq $false) {
            $Status = "Warning"
            $Message = "La destination ne répond pas aux requêtes ICMP"
            $MessageKey = "Rules.Connectivity.ICMP.Unreachable"
        }
        elseif ($Result.PacketLossPercentage -gt 0) {
            $Status = "Warning"
            $Message = "Une perte de paquets a été détectée"
            $MessageKey = "Rules.Connectivity.ICMP.PacketLoss"
        }
        elseif ($Result.Reachable -eq $true) {
            $Status = "OK"
            $Message = "La destination répond correctement"
            $MessageKey = "Rules.Connectivity.ICMP.Reachable"
        }
    }

    return New-SDAnalysisResult `
        -ID $ID `
        -Status $Status `
        -Target $Target `
        -Message $Message `
        -MessageKey $MessageKey `
        -Value $Result.PacketLossPercentage `
        -Unit "%"
}


function Test-SDDNSConnectivityRule {
    param (
        [PSCustomObject]$Result
    )

    if ($Result.ResolutionSucceeded -eq $true) {
        $Status = "OK"
        $Message = "La résolution DNS fonctionne correctement"
        $MessageKey = "Rules.Connectivity.DNS.Resolved"
        $Value = $Result.ResolutionTime
    }
    elseif ($Result.ResolutionSucceeded -eq $false) {
        $Status = "Warning"
        $Message = "Impossible de résoudre le nom de domaine"
        $MessageKey = "Rules.Connectivity.DNS.ResolutionFailed"
        $Value = $null
    }
    else {
        $Status = "Unknown"
        $Message = "Impossible de déterminer le résultat du test DNS"
        $MessageKey = "Rules.Connectivity.DNS.UnknownResult"
        $Value = $null
    }

    return New-SDAnalysisResult `
        -ID "CONNECTIVITY_DNS" `
        -Status $Status `
        -Target "DNS" `
        -Message $Message `
        -MessageKey $MessageKey `
        -Value $Value `
        -Unit "ms"
}


function Invoke-SDConnectivityAnalysis {
    param (
        [array]$GatewayConnectivity,
        [PSCustomObject]$InternetConnectivity,
        [PSCustomObject]$DNSConnectivity,

        [Parameter(Mandatory)]
        [double]$LatencyWarningThreshold,

        [Parameter(Mandatory)]
        [double]$LatencyErrorThreshold
    )

    if ($GatewayConnectivity.Count -eq 0) {
         New-SDAnalysisResult `
            -ID "CONNECTIVITY_GATEWAY" `
            -Status "Unknown" `
            -Target "Passerelle" `
            -TargetKey "Rules.Connectivity.Gateway.Target" `
            -Message "Aucune passerelle éligible au test" `
            -MessageKey "Rules.Connectivity.Gateway.NotAvailable" `
            -Value $null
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
                -Target $Gateway.InterfaceName `
                -WarningThreshold $LatencyWarningThreshold `
                -ErrorThreshold $LatencyErrorThreshold
        }
    }

    Test-SDICMPConnectivityRule `
        -Result $InternetConnectivity `
        -ID "CONNECTIVITY_INTERNET" `
        -Target "Internet"
    Test-SDICMPLatencyRule `
        -Result $InternetConnectivity `
        -ID "CONNECTIVITY_INTERNET_LATENCY" `
        -Target "Internet" `
        -WarningThreshold $LatencyWarningThreshold `
        -ErrorThreshold $LatencyErrorThreshold

    Test-SDDNSConnectivityRule -Result $DNSConnectivity
}

function Test-SDICMPLatencyRule {
    param (
        [PSCustomObject]$Result,
        [string]$ID,
        [string]$Target,

        [Parameter(Mandatory)]
        [double]$WarningThreshold = 150,

        [Parameter(Mandatory)]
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
        throw "Invalid ICMP latency threshold configuration."
    }
    
    $Status = "Unknown"
    $Message = "Impossible de mesurer le temps de réponse ICMP"
    $MessageKey = "Rules.Connectivity.Latency.Unknown"

    if ($null -eq $Result -or $Result.CollectionSucceeded -ne $true) {
        $Status = "Unknown"
        $Message = "Impossible de mesurer le temps de réponse ICMP"
        $MessageKey = "Rules.Connectivity.Latency.Unknown"
    } elseif ($Result.Reachable -eq $false) {
        $Status = "Skipped"
        $Message = "Contrôle ignoré : la destination ne répond pas"
        $MessageKey = "Rules.Connectivity.Latency.Skipped"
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
        $MessageKey = "Rules.Connectivity.Latency.Unknown"
    } elseif ($Result.AverageResponseTime -lt $WarningThreshold){
        $Status = "OK"
        $Message = "Temps de réponse ICMP normal"
        $MessageKey = "Rules.Connectivity.Latency.Normal"
    } elseif ($Result.AverageResponseTime -lt $ErrorThreshold) {
        $Status = "Warning"
        $Message = "Temps de réponse ICMP élevé"
        $MessageKey = "Rules.Connectivity.Latency.High"
    } elseif ($Result.AverageResponseTime -ge $ErrorThreshold) {
        $Status = "Error"
        $Message = "Temps de réponse ICMP critique"
        $MessageKey = "Rules.Connectivity.Latency.Critical"
    } 
    return New-SDAnalysisResult `
        -ID $ID `
        -Status $Status `
        -Target $Target `
        -Message $Message `
        -MessageKey $MessageKey `
        -Value $Result.AverageResponseTime `
        -Unit "ms" `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold
}