function Get-SDConnectivityStatus {
    param (
        [parameter(Mandatory=$true)]
        [AllowNull()]
        [PSCustomObject]$Connectivity,

        [PSCustomObject]$Localization = (Get-SDLocalization)
    )

    if ($Connectivity.CollectionSucceeded -ne $true) {
        $ConnectivityStatusMsg = Get-SDLocalizedString -Key 'Common.Unknown' -Localization $Localization
        $ConnectivityStatusClass = 'status-unknown'
    } elseif ($Connectivity.Reachable -eq $false) {
        $ConnectivityStatusMsg = Get-SDLocalizedString -Key 'HtmlReport.Status.Connectivity.Unreachable' -Localization $Localization

        $ConnectivityStatusClass = 'status-warning'
    } elseif ($Connectivity.Reachable -ne $true) {
        $ConnectivityStatusMsg = Get-SDLocalizedString -Key 'Common.Unknown' -Localization $Localization
        $ConnectivityStatusClass = 'status-unknown'
    } elseif ($Connectivity.PacketLossPercentage -gt 0) {
        $ConnectivityStatusMsg = Get-SDLocalizedString -Key 'HtmlReport.Status.Connectivity.PacketLoss' -Localization $Localization
        $ConnectivityStatusClass = 'status-warning'
    } else {
        $ConnectivityStatusMsg = Get-SDLocalizedString -Key 'HtmlReport.Status.Connectivity.Reachable' -Localization $Localization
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
        [PSCustomObject]$Diagnostic,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )

    $Adapters = @(
        $Diagnostic.Network.Adapters |
            Where-Object { $null -ne $_ }
    )

    if (@($Adapters).Count -eq 0) {
        $EmptyMessage = Get-SDLocalizedString -Key 'HtmlReport.Messages.NoNetworkInterfaces' -Localization $Localization
        $EmptyMessage = [System.Net.WebUtility]::HtmlEncode($EmptyMessage)
        $Rows = @"
<p class="empty-state">
    $EmptyMessage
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
        $IPv4Label = Get-SDLocalizedString -Key 'HtmlReport.Network.Labels.IPv4Address' -Localization $Localization
        $InterfaceStateLabel = Get-SDLocalizedString -Key 'HtmlReport.Network.Labels.InterfaceState' -Localization $Localization
        $DefaultGatewayLabel = Get-SDLocalizedString -Key 'HtmlReport.Network.Labels.DefaultGateway' -Localization $Localization
        $DNSServerLabel = Get-SDLocalizedString -Key 'HtmlReport.Network.Labels.DNSServers' -Localization $Localization
        $DHCPLabel = Get-SDLocalizedString -Key 'HtmlReport.Network.Labels.DHCP' -Localization $Localization
        $DefaultRouteLabel = Get-SDLocalizedString -Key 'HtmlReport.Network.Labels.DefaultRoute' -Localization $Localization

        $IPv4Label = [System.Net.WebUtility]::HtmlEncode($IPv4Label)
        $InterfaceStateLabel = [System.Net.WebUtility]::HtmlEncode($InterfaceStateLabel)
        $DefaultGatewayLabel = [System.Net.WebUtility]::HtmlEncode($DefaultGatewayLabel)
        $DNSServerLabel = [System.Net.WebUtility]::HtmlEncode($DNSServerLabel)
        $DHCPLabel = [System.Net.WebUtility]::HtmlEncode($DHCPLabel)
        $DefaultRouteLabel = [System.Net.WebUtility]::HtmlEncode($DefaultRouteLabel)

        $Rows = foreach ($Adapter in $Adapters) {
            $NetworkResult = $Diagnostic.Analysis.Network |
                Where-Object { $_.Target -eq $Adapter.InterfaceName } |
                Sort-Object -Property { $StatusPriority[$_.Status] } -Descending |
                Select-Object -First 1

            if ($null -eq $NetworkResult) {
                $Status = "Unknown"
            } else {
                $Status = $NetworkResult.Status
            }

            $StatusText = Format-SDStatusLabel -Value $Status -Localization $Localization
            $DotClass = Get-SDHtmlStatusClass -Status $Status
            $StatusClass = "status-$DotClass"

            $InterfaceState = Format-SDInterfaceStatus -Value $Adapter.InterfaceStatus -Localization $Localization
            
            $Name = [System.Net.WebUtility]::HtmlEncode($Adapter.InterfaceName)
            $InterfaceState = [System.Net.WebUtility]::HtmlEncode($InterfaceState)
            $Description = [System.Net.WebUtility]::HtmlEncode($Adapter.InterfaceDescription)
            if ($null -eq $Adapter.InterfaceIPV4Address) {
                $IPv4 = "—"
            } else {
                $IPv4 = "$($Adapter.InterfaceIPV4Address)/$($Adapter.InterfaceIPPrefixLength)"
            }
            $IPv4 = [System.Net.WebUtility]::HtmlEncode($IPv4)

            $StatusText = [System.Net.WebUtility]::HtmlEncode($StatusText)
            if ($null -eq $Adapter.InterfaceDefaultGateway) {
                $Gateway = "—"
            } else {
                $Gateway = [System.Net.WebUtility]::HtmlEncode($Adapter.InterfaceDefaultGateway)
            }

            $DnsServers = $Adapter.InterfaceDNSServers -join ', '
            if ([string]::IsNullOrWhiteSpace($DnsServers)) {
                $DnsServers = '—'
            } else {
                $DnsServers = [System.Net.WebUtility]::HtmlEncode($DnsServers)
            }
            
            $DHCP = Format-SDDHCPStatus -Value $Adapter.InterfaceDHCPStatus -Localization $Localization
            $DefaultRoute = Format-SDBoolean -Value $Adapter.HasDefaultRoute -Localization $Localization
            
            
            $DHCP = [System.Net.WebUtility]::HtmlEncode($DHCP)
            $DefaultRoute = [System.Net.WebUtility]::HtmlEncode($DefaultRoute)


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
        <span class="detail-label">$IPv4Label</span>
        <span class="detail-value">$IPv4</span>
    </div>

    <div class="detail-row">
        <span class="detail-label">$InterfaceStateLabel</span>
        <span class="detail-value">$InterfaceState</span>
    </div>

    <div class="detail-row">
        <span class="detail-label">$DefaultGatewayLabel</span>
        <span class="detail-value">$Gateway</span>
    </div>

    <div class="detail-row">
        <span class="detail-label">$DNSServerLabel</span>
        <span class="detail-value">$DnsServers</span>
    </div>

    <div class="detail-row">
        <span class="detail-label">$DHCPLabel</span>
        <span class="detail-value">$DHCP</span>
    </div>

    <div class="detail-row">
        <span class="detail-label">$DefaultRouteLabel</span>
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
        [PSCustomObject]$Diagnostic,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )
    $Connectivity = $Diagnostic.Connectivity
    
    $Rows = @()

    if ($null -ne $Connectivity) { 
        $Rows = foreach ($Connection in $Connectivity.PSObject.Properties) {
            if ($Connection.Name -notin @('Gateway', 'Internet', 'DNS')) {
                continue
            }
            foreach ($Result in $Connection.Value) {
                if ($null -eq $Result) {
                    continue
                }
                switch ($Connection.Name) {
                    "Gateway" { 
                        $TestName = Get-SDLocalizedString `
                            -Key 'HtmlReport.Network.Tests.Gateway' `
                            -Arguments @($Result.InterfaceName) `
                            -Localization $Localization
                        $Destination =  $Result.Gateway
                        $Latency = Format-SDLatency -Value $Result.AverageResponseTime -Localization $Localization
                        $PacketLoss = Format-SDPercentage -Value $Result.PacketLossPercentage -Localization $Localization
                    }
                    "Internet" { 
                        $TestName = Get-SDLocalizedString -Key 'HtmlReport.Network.Tests.Internet' -Localization $Localization
                        $Destination =  $Result.Destination
                        $Latency = Format-SDLatency -Value $Result.AverageResponseTime -Localization $Localization
                        $PacketLoss = Format-SDPercentage -Value $Result.PacketLossPercentage -Localization $Localization
                    }
                    "DNS" { 
                        $TestName = Get-SDLocalizedString -Key 'HtmlReport.Network.Tests.DNS' -Localization $Localization 
                        $Destination =  $Result.DomainName
                        $Latency = Format-SDLatency -Value $Result.ResolutionTime -Localization $Localization
                        $PacketLoss = "—"
                    }
                }
                if ($Connection.Name -ne "DNS") {
                    $Status = Get-SDConnectivityStatus -Connectivity $Result -Localization $Localization
                    $StatusText = $Status.Message
                    $StatusClass = $Status.Class
                } else {
                    if ($null -eq $Result.ResolutionSucceeded) {
                        $StatusText = Get-SDLocalizedString -Key 'Common.Unknown' -Localization $Localization
                        $StatusClass = "status-unknown"
                    } elseif ($Result.ResolutionSucceeded -eq $true) {
                        $StatusText = Get-SDLocalizedString -Key 'HtmlReport.Status.DNS.Succeeded' -Localization $Localization
                        $StatusClass = "status-success"
                    } else {
                        $StatusText = Get-SDLocalizedString -Key 'HtmlReport.Status.DNS.Failed' -Localization $Localization
                        $StatusClass = "status-error"
                    }
                }
                $TestName = [System.Net.WebUtility]::HtmlEncode($TestName)
                $Destination = [System.Net.WebUtility]::HtmlEncode($Destination)
                $StatusText = [System.Net.WebUtility]::HtmlEncode($StatusText)
                $Latency = [System.Net.WebUtility]::HtmlEncode($Latency)
                $PacketLoss = [System.Net.WebUtility]::HtmlEncode($PacketLoss)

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
    if (@($Rows).Count -eq 0) {
        $EmptyMessage = Get-SDLocalizedString -Key 'HtmlReport.Messages.NoConnectivityResults' -Localization $Localization
        $EmptyMessage = [System.Net.WebUtility]::HtmlEncode($EmptyMessage)

        $Rows = @"
<tr>
    <td colspan="5" class="empty-state">
        $EmptyMessage
    </td>
</tr>
"@
    }

    $Rows -join "`n"
}
