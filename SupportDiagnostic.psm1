

function Get-SDSystemInfo {
    $OperatingSystem = $null
    $ComputerSystem = $null
    $Bios = $null
    $UpTime = $null
    try {
        $OperatingSystem = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    }
    catch {
        Write-Warning "Impossible de recuperer les informations du systeme d'operation : $($_.Exception.Message)"
    }
    try {
        $ComputerSystem = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
    }
    catch {
        Write-Warning "Impossible de recuperer les informations systeme du poste : $($_.Exception.Message)"
    }
    try {
        $Bios = Get-CimInstance Win32_BIOS -ErrorAction Stop
    }
    catch {
        Write-Warning "Impossible de recuperer les informations BIOS : $($_.Exception.Message)"
    }
    

    if ($null -ne $OperatingSystem -and $null -ne $OperatingSystem.LastBootUpTime) {
        $UpTime = New-TimeSpan -Start $OperatingSystem.LastBootUpTime -End (Get-Date)
    }
    
    $SystemInfo = [PSCustomObject]@{
        ComputerName = $env:COMPUTERNAME
        Manufacturer = $ComputerSystem.Manufacturer
        Model = $ComputerSystem.Model

        SerialNumber = $Bios.SerialNumber
        BiosVersion = $Bios.BIOSVersion
    
        WindowsName = $OperatingSystem.Caption
        WindowsVersion = $OperatingSystem.Version
        WindowsBuild = $OperatingSystem.BuildNumber
        Architecture = $OperatingSystem.OSArchitecture
        LastBootTime = $OperatingSystem.LastBootUpTime
        UpTime = $UpTime
    }
    
    $SystemInfo
}

function Get-SDHardwareInfo {
    $ProcessorInfo = $null
    $OperatingSystem = $null
    $TotalMemory = $null
    $AvailableMemory = $null
    $UsedMemoryPercentage = $null
    $UsedMemory = $null
    $Volumes = @()

    try {
        $ProcessorInfo = Get-CimInstance Win32_Processor -ErrorAction Stop
    }
    catch {
        Write-Warning "Impossible de recuperer les informations du processeur : $($_.Exception.Message)"
    }
    try {
        $OperatingSystem = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    }
    catch {
        Write-Warning "Impossible de recuperer les informations du systeme d'operation : $($_.Exception.Message)"
    }
    try {
        $Volumes = Get-Volume -ErrorAction Stop
    }
    catch {
        Write-Warning "Impossible de recuperer les informations de volume : $($_.Exception.Message)"
    }

    if ($null -ne $OperatingSystem -and $OperatingSystem.TotalVisibleMemorySize  -gt 0) {
        $TotalMemory = [Math]::Round($OperatingSystem.TotalVisibleMemorySize / 1mb, 2)
        $AvailableMemory = [Math]::Round($OperatingSystem.FreePhysicalMemory / 1mb, 2)
        $UsedMemory = [Math]::Round($TotalMemory - $AvailableMemory, 2)
        $UsedMemoryPercentage = [Math]::Round(
            (($OperatingSystem.TotalVisibleMemorySize - $OperatingSystem.FreePhysicalMemory) /
            $OperatingSystem.TotalVisibleMemorySize) * 100,
            2
        )
    }

    $VolumeResult = @()

    
    $VolumeResult = @(foreach ($Volume in $Volumes) { 
        if (
            $null -ne $Volume -and 
            $Volume.Size -gt 0 -and 
            $null -ne $Volume.DriveLetter
           ) 
        {
            $TotalSize = [Math]::Round($Volume.Size / 1GB, 2)
            $RemainingSize = [Math]::Round($Volume.SizeRemaining / 1GB, 2)
            $Return = [PSCustomObject]@{
                VolumeLetter = $Volume.DriveLetter
                VolumeTotalSize = $TotalSize
                VolumeRemainingSize = $RemainingSize
                VolumeUsedSpace  = [Math]::Round($TotalSize - $RemainingSize, 2)
                VolumeFreeSpacePercent = [Math]::Round(($Volume.SizeRemaining / $Volume.Size) * 100, 2)
            }  
            $Return
        }
    })

    $HardwareInfo = [PSCustomObject]@{
        ProcessorName = $ProcessorInfo.Name
        CoresCount = $ProcessorInfo.NumberOfCores
        ThreadCount = $ProcessorInfo.NumberOfLogicalProcessors

        TotalMemory = $TotalMemory
        AvailableMemory = $AvailableMemory
        UsedMemory = $UsedMemory
        UsedMemoryPercentage = $UsedMemoryPercentage

        Volumes = $VolumeResult
    }

    $HardwareInfo
}

Export-ModuleMember -Function Get-SDSystemInfo
Export-ModuleMember -Function Get-SDHardwareInfo