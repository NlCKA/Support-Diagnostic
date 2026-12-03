function Get-SDServiceInfo {
    $Services = $null
    try {
        $Services = Get-CimInstance -ClassName Win32_Service -ErrorAction Stop
        $CollectionSucceed = $true
    }
    catch {
        Write-Warning "Impossible de recuperer les informations des services : $($_.Exception.Message)"    
        $CollectionSucceed = $false
    }
    $MonitoredServices = @(
        "Dhcp",
        "Dnscache",
        "Spooler",
        "EventLog",
        "wuauserv",
        "WlanSvc",
        "Winmgmt",
        "BITS"
    )

    $AllServices = @(if ($CollectionSucceed) {
        @(foreach ($Service in $MonitoredServices) {
            # Write-Host $Service
            if ($Service -in $Services.Name) {
                $Object = $Services | Where-Object { $_.Name -eq $Service }
                [PSCustomObject]@{
                    ServiceName = $Service
                    ServiceExists = $true
                    ServiceDisplayName = $Object.DisplayName
                    ServiceState = $Object.State
                    ServiceStatus = $Object.Status
                    ServiceStartMode = $Object.StartMode
                    ServiceProcessId = $Object.ProcessId
                    ServiceExitCode = $Object.ExitCode
                }
            } else {
                [PSCustomObject]@{
                    ServiceName = $Service
                    ServiceExists = $false
                    ServiceDisplayName = $null
                    ServiceState = $null
                    ServiceStatus = $null
                    ServiceStartMode = $null
                    ServiceProcessId = $null
                    ServiceExitCode = $null
                }
            }
        })
    } else {
        @()
    })

    [PSCustomObject]@{
        CollectionSucceed = $CollectionSucceed
        Services = $AllServices
    }
}

$Result = Get-SDServiceInfo

$Result.Services
