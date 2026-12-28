function Test-SDStorageRule {
    param (
        [nullable[double]]$Value,
        [string]$VolumeLetter,
        [double]$WarningThreshold = 20,
        [double]$ErrorThreshold = 10
    )

    $SpacePercentStatus = Get-SDThresholdStatus `
        -Value $Value `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold `
        -Direction "LowerIsWorse"

    switch ($SpacePercentStatus) {
        "OK" { 
            $SpaceStatusMessage = "Espace disque disponible suffisant"
            $MessageKey = "Rules.Hardware.Storage.SufficientSpace"
        }
        "Warning" { 
            $SpaceStatusMessage = "Espace disque disponible faible"
            $MessageKey = "Rules.Hardware.Storage.LowSpace"
        }
        "Error" { 
            $SpaceStatusMessage = "Espace disque disponible critique" 
            $MessageKey = "Rules.Hardware.Storage.CriticalSpace"
        }
        Default { 
            $SpaceStatusMessage = "Impossible de déterminer le statut du disque" 
            $MessageKey = "Rules.Hardware.Storage.UnknownStatus"
        }
    }

    return New-SDAnalysisResult `
        -ID "STORAGE_FREE_SPACE" `
        -Status $SpacePercentStatus `
        -Target "${VolumeLetter}:" `
        -Message $SpaceStatusMessage `
        -MessageKey $MessageKey `
        -Value $Value `
        -Unit "%" `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold `
        -AdditionalProperties @{
            Volume = $VolumeLetter
        }
}

function Test-SDMemoryRule {
    param (
        [nullable[double]]$Value,
        [double]$WarningThreshold = 80,
        [double]$ErrorThreshold = 90
    )
    $UsedPercentStatus = Get-SDThresholdStatus `
        -Value $Value `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold `
        -Direction "HigherIsWorse"

    switch ($UsedPercentStatus) {
        "OK" { 
            $MemoryStatusMessage = "Utilisation de la mémoire normale"
            $MessageKey = "Rules.Hardware.Memory.NormalUsage"
        }
        "Warning" { 
            $MemoryStatusMessage = "Utilisation de la mémoire élevée"
            $MessageKey = "Rules.Hardware.Memory.HighUsage"
        }
        "Error" { 
            $MemoryStatusMessage = "Utilisation de la mémoire critique"
            $MessageKey = "Rules.Hardware.Memory.CriticalUsage"
        }
        "Unknown" { 
            $MemoryStatusMessage = "Impossible de déterminer l'utilisation de la mémoire"
            $MessageKey = "Rules.Hardware.Memory.UnknownUsage"
        }
        Default { 
            $MemoryStatusMessage = "Impossible de déterminer le statut de la mémoire" 
            $MessageKey = "Rules.Hardware.Memory.UnknownStatus"
        }
    }

    $MemoryReturn = New-SDAnalysisResult `
        -ID "MEMORY_USED" `
        -Status $UsedPercentStatus `
        -Target "RAM" `
        -Message $MemoryStatusMessage `
        -MessageKey $MessageKey `
        -Value $Value `
        -Unit "%" `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold

    return $MemoryReturn
}
function Invoke-SDDiagnostic {
    param(
        [pscustomobject]$Localization = (Get-SDLocalization),
        [hashtable]$Configuration = (Get-SDConfiguration)
    )

    $StartedAt = Get-Date
    $SystemInfo = Get-SDSystemInfo -Localization $Localization
    $HardwareInfo = Get-SDHardwareInfo -Localization $Localization
    $NetworkInfo = Get-SDNetworkInfo -Localization $Localization
    $ServicesInfo = Get-SDServiceInfo `
        -Localization $Localization `
        -MonitoredServices $Configuration.Services.MonitoredServices

    $EventLogInfo = Get-SDEventLogInfo `
        -Localization $Localization `
        -Hours $Configuration.EventLogs.Hours `
        -LogNames $Configuration.EventLogs.LogNames `
        -Levels $Configuration.EventLogs.Levels

    $InternetConnectivity = Get-SDInternetConnectivity `
        -Destination $configuration.Network.InternetDestination `
        -PacketsSent $Configuration.Network.PingCount `
        -Timeout $Configuration.Network.PingTimeout
    $DNSConnectivity = Get-SDDNSConnectivity -DomainName $Configuration.Network.DNSDomain
    $GatewayConnectivity = @(Get-SDGatewayConnectivity `
        -NetworkInfo $NetworkInfo `
        -PacketsSent $Configuration.Network.PingCount `
        -Timeout $Configuration.Network.PingTimeout
    )
    $ConnectivityAnalysis = @(Invoke-SDConnectivityAnalysis `
        -GatewayConnectivity $GatewayConnectivity `
        -InternetConnectivity $InternetConnectivity `
        -DNSConnectivity $DNSConnectivity `
        -LatencyWarningThreshold $Configuration.Network.LatencyWarningThreshold `
        -LatencyErrorThreshold $Configuration.Network.LatencyErrorThreshold
    )
    $StorageAnalysis = @(Invoke-SDStorageAnalysis `
        -Hardware $HardwareInfo `
        -WarningThreshold $Configuration.Storage.WarningThreshold `
        -ErrorThreshold $Configuration.Storage.ErrorThreshold
    )
    $NetworkAnalysis = @(Invoke-SDNetworkAnalysis -Network $NetworkInfo)
    $MemoryAnalysis = @(Invoke-SDMemoryAnalysis `
        -Hardware $HardwareInfo `
        -WarningThreshold $Configuration.Memory.WarningThreshold `
        -ErrorThreshold $Configuration.Memory.ErrorThreshold)
    $ServicesAnalysis = @(Invoke-SDServiceAnalysis -Services $ServicesInfo)
    $EventsAnalysis = @(Invoke-SDEventLogAnalysis `
        -EventLogInfo $EventLogInfo `
        -RecurringEventThreshold $Configuration.EventLogs.RecurringEventThreshold
    )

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
        $Hardware,

        [parameter(Mandatory=$true)]
        [double]$WarningThreshold,

        [parameter(Mandatory=$true)]
        [double]$ErrorThreshold
    )

    if ($Hardware.VolumeCollectionSucceeded) {

        $Volumes = $Hardware.Volumes | Sort-Object -Property VolumeLetter
    
        $Result = foreach ($Volume in $Volumes) {
            Test-SDStorageRule `
                -Value $Volume.VolumeFreeSpacePercent `
                -VolumeLetter $Volume.VolumeLetter `
                -WarningThreshold $WarningThreshold `
                -ErrorThreshold $ErrorThreshold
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
        [PSCustomObject]$EventLogInfo,

        [Parameter(Mandatory)]
        [int]$RecurringEventThreshold
    )
    $Events = $EventLogInfo.Events
    if ($EventLogInfo.CollectionSucceeded) {
        Test-SDUnexpectedShutdownRule -Events $Events
        Test-SDHardwareEventRule -Events $Events
        Test-SDStorageEventRule -Events $Events
        Test-SDApplicationCrashRule -Events $Events
        Test-SDRecurringEventRule `
            -Events $Events `
            -Threshold $RecurringEventThreshold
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