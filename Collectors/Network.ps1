function Get-SDNetworkInfo {
    $NetAdapterInfo = $null
    try {
        $NetAdapterInfo = Get-NetAdapter -ErrorAction Stop
    }
    catch {
        Write-Warning "Impossible de recuperer les informations de l'adaptateur réseau : $($_.Exception.Message)"
    }

    $AdapterInfo = @(foreach ($Adapter in $NetAdapterInfo) {
            if ($null -ne $Adapter -and  $null -ne $Adapter.ifIndex) {
            $IPConfig = Get-NetIPConfiguration -InterfaceIndex $Adapter.ifIndex
            $Return = [PSCustomObject]@{
               InterfaceIndex = $Adapter.ifIndex
               InterfaceName = $Adapter.Name
               InterfaceDescription = $Adapter.InterfaceDescription
               InterfaceStatus = $Adapter.Status

               InterfaceIPV4Address = $IPConfig.IPv4Address.IPAddress
               InterfaceIPPrefixLength = $IPConfig.IPv4Address.PrefixLength
               InterfaceDefaultGateway = $IPConfig.IPv4DefaultGateway.NextHop
            }
            $Return 
        }
    })

    

    $NetworkInfo = [PSCustomObject]@{
        Adapter = $AdapterInfo
    }
    
    $NetworkInfo
}