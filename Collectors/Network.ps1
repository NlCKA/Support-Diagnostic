function Get-SDNetworkInfo {
    param (
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $NetAdapterInfo = $null
    $DefaultRoutes = $null  
    $AdapterCollectionSucceeded = $false
    $RouteCollectionSucceeded = $false

    try {
        $NetAdapterInfo = Get-NetAdapter -ErrorAction Stop
        $AdapterCollectionSucceeded = $true
    }
    catch {
        Write-SDLocalizedWarning `
            -Key 'Collectors.NetworkAdaptersFailed' `
            -Localization $Localization `
            -Arguments @($_.Exception.Message)
    }
    try {
        $DefaultRoutes = @(
            Get-NetRoute -AddressFamily IPv4 -ErrorAction Stop |
                Where-Object { $_.DestinationPrefix -eq "0.0.0.0/0" }
        )
        $RouteCollectionSucceeded = $true
    }
    catch {
        Write-SDLocalizedWarning `
            -Key 'Collectors.DefaultRoutesFailed' `
            -Localization $Localization `
            -Arguments @($_.Exception.Message)
    }
    

    $AdapterInfo = @(foreach ($Adapter in $NetAdapterInfo) {
        $DNSInfo = $null
        $DHCPInfo = $null
        $IPConfig = $null
        if ($null -ne $Adapter -and  $null -ne $Adapter.ifIndex) {
            try {
                $DNSInfo = Get-DnsClientServerAddress -InterfaceIndex $Adapter.ifIndex -AddressFamily "IPv4"  -ErrorAction Stop
            }
            catch {
                Write-SDLocalizedWarning `
                    -Key 'Collectors.DNSFailed' `
                    -Localization $Localization `
                    -Arguments @($_.Exception.Message)
            }
            try {
                
                $IPConfig = Get-NetIPConfiguration -InterfaceIndex $Adapter.ifIndex -ErrorAction Stop
            }
            catch {
                Write-SDLocalizedWarning `
                    -Key 'Collectors.NetworkInterfaceFailed' `
                    -Localization $Localization `
                    -Arguments @($_.Exception.Message)
            }
            try {
                $DHCPInfo = Get-NetIPInterface -AddressFamily IPv4 -InterfaceIndex $Adapter.ifIndex -ErrorAction Stop
            }
            catch {
                Write-SDLocalizedWarning `
                    -Key 'Collectors.DHCPFailed' `
                    -Localization $Localization `
                    -Arguments @($_.Exception.Message)
            }
            $interfaceRoutes = @(
                $DefaultRoutes | Where-Object {
                    $_.InterfaceIndex -eq $Adapter.ifIndex 
                }
            )
            if ($RouteCollectionSucceeded) {
                $HasDefaultRoute = ($interfaceRoutes.Count -gt 0)
            }
            else {
                $HasDefaultRoute = $null
            }

            $Return = [PSCustomObject]@{
                InterfaceIndex = $Adapter.ifIndex
                InterfaceName = $Adapter.Name
                InterfaceDescription = $Adapter.InterfaceDescription
                InterfaceStatus = $Adapter.Status

                InterfaceIPV4Address = $IPConfig.IPv4Address.IPAddress
                InterfaceIPPrefixLength = $IPConfig.IPv4Address.PrefixLength
                InterfaceDefaultGateway = $IPConfig.IPv4DefaultGateway.NextHop
                

                InterfaceDNSServers = $DNSInfo.ServerAddresses
                
                InterfaceDHCPStatus = $DHCPInfo.Dhcp

                HasDefaultRoute = $HasDefaultRoute
            }

        $Return 
        }
    })

    

    $NetworkInfo = [PSCustomObject]@{
        AdapterCollectionSucceeded = $AdapterCollectionSucceeded
        RouteCollectionSucceeded = $RouteCollectionSucceeded
        Adapters = $AdapterInfo
    }
    
    $NetworkInfo
}