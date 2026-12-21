function Get-SDConnectivityStatus {
    param (
        [parameter(Mandatory=$true)]
        [AllowNull()]
        [PSCustomObject]$Connectivity
    )

    if ($Connectivity.CollectionSucceeded -ne $true) {
        $ConnectivityStatusMsg = 'Indéterminé'
        $ConnectivityStatusClass = 'status-unknown'
    } elseif ($Connectivity.Reachable -eq $false) {
        $ConnectivityStatusMsg = 'Sans réponse ICMP'

        $ConnectivityStatusClass = 'status-warning'
    } elseif ($Connectivity.Reachable -ne $true) {
        $ConnectivityStatusMsg = 'Indéterminé'
        $ConnectivityStatusClass = 'status-unknown'
    } elseif ($Connectivity.PacketLossPercentage -gt 0) {
        $ConnectivityStatusMsg = 'Accessible avec perte de paquets'
        $ConnectivityStatusClass = 'status-warning'
    } else {
        $ConnectivityStatusMsg = 'Accessible'
        $ConnectivityStatusClass = 'status-success'
    }

    $Return = [PSCustomObject]@{
        Message = $ConnectivityStatusMsg
        Class = $ConnectivityStatusClass
    }
    $Return
}

function Format-SDHtmlNetworkInterfaces  {
    param (
        [PSCustomObject]$Diagnostic
    )

    $Adapters = @(
        $Diagnostic.Network.Adapters |
            Where-Object { $null -ne $_ }
    )

    if (@($Adapters).Count -eq 0) {
        $Rows = @"
<p class="empty-state">
    Aucune interface réseau disponible.
</p>
"@
    } else {
        $StatusPriority = @{
            Error   = 6
            Warning = 5
            Unknown = 4
            Info    = 3
            OK      = 2
            Skipped = 1
        }
        $Rows = foreach ($Adapter in $Adapters) {
            $NetworkResult = $Diagnostic.Analysis.Network |
                Where-Object { $_.Target -eq $Adapter.InterfaceName } |
                Sort-Object -Property { $StatusPriority[$_.Status] } -Descending |
                Select-Object -First 1

            if ($null -eq $NetworkResult) {
                $StatusText = "Unknown"
            } else {
                $StatusText = Format-SDStatusLabel -Value $NetworkResult.Status
            }

            $DotClass = Get-SDHtmlStatusClass -Status $StatusText
            $StatusClass = "status-$DotClass"
            
            $Name = [System.Net.WebUtility]::HtmlEncode($Adapter.InterfaceName)
            $InterfaceState = [System.Net.WebUtility]::HtmlEncode((Format-SDInterfaceStatus -Value $Adapter.InterfaceStatus))
            $Description = [System.Net.WebUtility]::HtmlEncode($Adapter.InterfaceDescription)
            if ($null -eq $Adapter.InterfaceIPV4Address) {
                $IPv4 = "—"
            } else {
                $IPv4 = "$($Adapter.InterfaceIPV4Address)/$($Adapter.InterfaceIPPrefixLength)"
            }

            $StatusText = [System.Net.WebUtility]::HtmlEncode($StatusText)
            if ($null -eq $Adapter.InterfaceDefaultGateway) {
                $Gateway = "—"
            } else {
                $Gateway = [System.Net.WebUtility]::HtmlEncode($Adapter.InterfaceDefaultGateway)
            }
            if ([string]::IsNullOrWhiteSpace($Adapter.InterfaceDNSServers)) {
                $DnsServers = "—"
            } else {
                $DnsServers = [System.Net.WebUtility]::HtmlEncode($Adapter.InterfaceDNSServers)
            }
            $DHCP = [System.Net.WebUtility]::HtmlEncode((Format-SDDHCPStatus -Value $Adapter.InterfaceDHCPStatus))
            $DefaultRoute = [System.Net.WebUtility]::HtmlEncode((Format-SDBoolean -Value $Adapter.HasDefaultRoute))

            @"
<div class="network-interface">
    <div class="interface-header">
        <span class="interface-name">$Name</span>

        <div class="interface-status $StatusClass">
            <span class="legend-dot $DotClass"></span>
            <span>$StatusText</span>
        </div>
    </div>

    <p class="interface-description">$Description</p>

    <div class="detail-row">
        <span class="detail-label">Adresse IPv4</span>
        <span class="detail-value">$IPv4</span>
    </div>

    <div class="detail-row">
        <span class="detail-label">État de l'interface</span>
        <span class="detail-value">$InterfaceState</span>
    </div>

    <div class="detail-row">
        <span class="detail-label">Passerelle par défaut</span>
        <span class="detail-value">$Gateway</span>
    </div>

    <div class="detail-row">
        <span class="detail-label">Serveurs DNS</span>
        <span class="detail-value">$DnsServers</span>
    </div>

    <div class="detail-row">
        <span class="detail-label">DHCP</span>
        <span class="detail-value">$DHCP</span>
    </div>

    <div class="detail-row">
        <span class="detail-label">Route par défaut</span>
        <span class="detail-value">$DefaultRoute</span>
    </div>
</div>
"@
        }
    }
    $Rows -join "`n"
}


function Format-SDHtmlConnectivityRows {
    param (
        [PSCustomObject]$Diagnostic
    )
    $Connectivity = $Diagnostic.Connectivity
    
    if ($null -eq $Connectivity) {
        $Rows = @"
<tr>
    <td colspan="5" class="empty-state">
        Aucun résultat de connectivité disponible.
    </td>
</tr>
"@
    } else { 
        $Rows = foreach ($Connection in $Diagnostic.Connectivity.PSObject.Properties) {
            foreach ($Result in $Connection.Value) {
                switch ($Connection.Name) {
                    "Gateway" { 
                        $TestName = "Passerelle ($($Result.InterfaceName))"
                        $Destination =  $Result.Gateway
                        $Latency = Format-SDLatency -Value $Result.AverageResponseTime
                        $PacketLoss = Format-SDPercentage -Value $Result.PacketLossPercentage
                    }
                    "Internet" { 
                        $TestName = "Internet" 
                        $Destination =  $Result.Destination
                        $Latency = "$($Result.AverageResponseTime) ms"
                        $PacketLoss = Format-SDPercentage -Value $Result.PacketLossPercentage
                    }
                    "DNS" { 
                        $TestName = "DNS" 
                        $Destination =  $Result.DomainName
                        $Latency = Format-SDLatency -Value $Result.ResolutionTime
                        $PacketLoss = "—"
                    }
                    Default { $TestName = "Unknown" }
                }
                $Status = Get-SDConnectivityStatus -Connectivity $Result
                if ($Connection.Name -ne "DNS") {
                    $Status = Get-SDConnectivityStatus -Connectivity $Result
                    $StatusText = $Status.Message
                    $StatusClass = $Status.Class
                } else {
                    if ($null -eq $Result.ResolutionSucceeded) {
                        $StatusText = "Indéterminé"
                        $StatusClass = "status-unknown"
                    } elseif ($Result.ResolutionSucceeded -eq $true) {
                        $StatusText = "Fonctionnelle"
                        $StatusClass = "status-success"
                    } else {
                        $StatusText = "Échec de résolution"
                        $StatusClass = "status-error"
                    }
                }

                $DotClass = $StatusClass -replace '^status-', ''      
                @"
<tr>
    <td>$TestName</td>
    <td>$Destination</td>
    <td>
        <div class="table-status $StatusClass">
            <span class="legend-dot $DotClass"></span>
            <span>$StatusText</span>
        </div>
    </td>
    <td>$Latency</td>
    <td>$PacketLoss</td>
</tr>
"@
            }
        }
        
    }
    $DotClass = $StatusClass -replace '^status-', ''

    $Rows -join "`n"
}
