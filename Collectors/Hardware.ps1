function Get-SDHardwareInfo {
    param (
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $ProcessorInfo = $null
    $OperatingSystem = $null
    $TotalMemory = $null
    $AvailableMemory = $null
    $UsedMemoryPercentage = $null
    $UsedMemory = $null
    $ProcessorCollectionSucceeded = $false
    $MemoryCollectionSucceeded = $false
    $VolumeCollectionSucceeded = $false
    $Volumes = @()

    try {
        $ProcessorInfo = Get-CimInstance Win32_Processor -ErrorAction Stop
        $ProcessorCollectionSucceeded = $true
    }
    catch {
        Write-SDLocalizedWarning `
            -Key 'Collectors.ProcessorFailed' `
            -Localization $Localization `
            -Arguments @($_.Exception.Message)
    }
    try {
        $OperatingSystem = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        $MemoryCollectionSucceeded = $true
    }
    catch {
        Write-SDLocalizedWarning `
            -Key 'Collectors.OperatingSystemFailed' `
            -Localization $Localization `
            -Arguments @($_.Exception.Message)
    }
    try {
        $Volumes = Get-Volume -ErrorAction Stop
        $VolumeCollectionSucceeded = $true
    }
    catch {
        Write-SDLocalizedWarning `
            -Key 'Collectors.VolumesFailed' `
            -Localization $Localization `
            -Arguments @($_.Exception.Message)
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
        ProcessorCollectionSucceeded = $ProcessorCollectionSucceeded
        MemoryCollectionSucceeded = $MemoryCollectionSucceeded
        VolumeCollectionSucceeded = $VolumeCollectionSucceeded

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