function Invoke-SDDiagnostic {
    param(
        [pscustomobject]$Localization = (Get-SDLocalization),
        [hashtable]$Configuration = (Get-SDConfiguration)
    )

    $StartedAt = Get-Date
    $SystemInfo = Get-SDSystemInfo -Localization $Localization
    $HardwareInfo = Get-SDHardwareInfo -Localization $Localization
    $NetworkInfo = Get-SDNetworkInfo -Localization $Localization
    $ServicesInfo = Get-SDServiceInfo -Localization $Localization
    $EventLogInfo = Get-SDEventLogInfo -Localization $Localization

    $InternetConnectivity = Get-SDInternetConnectivity -Destination "1.1.1.1" -PacketsSent $Configuration.Network.PingCount
    $DNSConnectivity = Get-SDDNSConnectivity -DomainName $Configuration.Network.DNSDomain
    $GatewayConnectivity = @(Get-SDGatewayConnectivity -NetworkInfo $NetworkInfo -PacketsSent $Configuration.Network.PingCount)
    $ConnectivityAnalysis = @(Invoke-SDConnectivityAnalysis -GatewayConnectivity $GatewayConnectivity -InternetConnectivity $InternetConnectivity -DNSConnectivity $DNSConnectivity)
    $StorageAnalysis = @(Invoke-SDStorageAnalysis -Hardware $HardwareInfo)
    $NetworkAnalysis = @(Invoke-SDNetworkAnalysis -Network $NetworkInfo)
    $MemoryAnalysis = @(Invoke-SDMemoryAnalysis `
        -Hardware $HardwareInfo `
        -WarningThreshold $Configuration.Memory.WarningThreshold `
        -ErrorThreshold $Configuration.Memory.ErrorThreshold)
    $ServicesAnalysis = @(Invoke-SDServiceAnalysis -Services $ServicesInfo)
    $EventsAnalysis = @(Invoke-SDEventLogAnalysis -EventLogInfo $EventLogInfo)

    $Analysis = [PSCustomObject]@{
        Storage = $StorageAnalysis
        Memory = $MemoryAnalysis
        Network = $NetworkAnalysis
        Services = $ServicesAnalysis
        Event = $EventsAnalysis
        Connectivity = $ConnectivityAnalysis
    }
    
    $Summary = Get-SDDiagnosticSummary -Analysis $Analysis
    $FinishedAt = Get-Date


    $Return = [PSCustomObject]@{
        StartedAt = $StartedAt
        FinishedAt = $FinishedAt
        System = $SystemInfo
        Hardware = $HardwareInfo
        Network = $NetworkInfo
        Services = $ServicesInfo
        EventLogs = $EventLogInfo
        Connectivity = [PSCustomObject]@{
            Gateway = $GatewayConnectivity
            Internet = $InternetConnectivity
            DNS = $DNSConnectivity
        }
        Analysis = $Analysis
        Summary = $Summary
        Duration = New-TimeSpan -Start $StartedAt -End $FinishedAt
    }

    $Return
}

function Invoke-SDStorageAnalysis {
    param (
        $Hardware
    )

    if ($Hardware.VolumeCollectionSucceeded) {

        $Volumes = $Hardware.Volumes | Sort-Object -Property VolumeLetter
    
        $Result = foreach ($Volume in $Volumes) {
            Test-SDStorageRule `
                -Value $Volume.VolumeFreeSpacePercent `
                -VolumeLetter $Volume.VolumeLetter
        }
    } else {
        $Result = New-SDAnalysisResult `
            -ID "STORAGE_COLLECTION" `
            -Status "Unknown" `
            -Target "Stockage" `
            -TargetKey "Rules.Collection.Storage.Target" `
            -Message "Impossible de récupérer les informations des volumes" `
            -MessageKey "Rules.Collection.Storage.Failed" `
            -Value $null
    }

    $Result
}

function Invoke-SDMemoryAnalysis {
    param (
        $Hardware,

        [Parameter(Mandatory)]
        [double]$WarningThreshold,

        [Parameter(Mandatory)]
        [double]$ErrorThreshold
    )

    $UsedPercentage = $Hardware.UsedMemoryPercentage

    $Result = Test-SDMemoryRule `
        -Value $UsedPercentage `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold
    
    $Result
}

function Invoke-SDNetworkAnalysis {
    param (
        $Network
    )
    if ($Network.AdapterCollectionSucceeded) {

        $Result = foreach ($Adapter in $Network.Adapters) {
            Test-SDAPIPARule `
                -Value $Adapter.InterfaceIPV4Address `
                -InterfaceName $Adapter.InterfaceName `
                -InterfaceStatus $Adapter.InterfaceStatus
    
            Test-SDGatewayRule `
                -InterfaceName $Adapter.InterfaceName `
                -InterfaceStatus $Adapter.InterfaceStatus `
                -DefaultGateway $Adapter.InterfaceDefaultGateway `
                -GatewayExpected $null
    
            Test-SDDefaultRouteRule `
                -InterfaceName $Adapter.InterfaceName `
                -InterfaceStatus $Adapter.InterfaceStatus `
                -DefaultGateway $Adapter.InterfaceDefaultGateway `
                -HasDefaultRoute $Adapter.HasDefaultRoute
        }
    } else {
        $Result = New-SDAnalysisResult `
            -ID "NETWORK_COLLECTION" `
            -Status "Unknown" `
            -Target "Interfaces réseau" `
            -TargetKey "Rules.Collection.Network.Target" `
            -Message "Impossible de récupérer les informations des interfaces réseau" `
            -MessageKey "Rules.Collection.Network.Failed" `
            -Value $null
    }
    $Result
}

function Invoke-SDServiceAnalysis {
    param (
        [PSCustomObject]$Services
    )
    if ($Services.CollectionSucceed) {
        $Return = @(foreach ($Service in $Services.Services) {
            Test-SDServiceRule -Service $Service
        })
    } else {
        $Return = New-SDAnalysisResult `
            -ID "SERVICE_COLLECTION" `
            -Status "Unknown" `
            -Target "Services Windows" `
            -TargetKey "Rules.Collection.Services.Target" `
            -Message "Impossible de récupérer les informations des services Windows" `
            -MessageKey "Rules.Collection.Services.Failed" `
            -Value $null
    }
    $Return
}

function Invoke-SDEventLogAnalysis {
    param (
        [PSCustomObject]$EventLogInfo
    )
    $Events = $EventLogInfo.Events
    if ($EventLogInfo.CollectionSucceeded) {
        Test-SDUnexpectedShutdownRule -Events $Events
        Test-SDHardwareEventRule -Events $Events
        Test-SDStorageEventRule -Events $Events
        Test-SDApplicationCrashRule -Events $Events
        Test-SDRecurringEventRule -Events $Events
    } else {
        New-SDAnalysisResult `
            -ID "EVENT_LOG_COLLECTION" `
            -Status "Unknown" `
            -Target "Journaux d'événements" `
            -TargetKey "Rules.Collection.EventLogs.Target" `
            -Message "Impossible de récupérer les journaux d'événements Windows" `
            -MessageKey "Rules.Collection.EventLogs.Failed" `
            -Value $null
    }
}