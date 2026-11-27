function Invoke-SDDiagnostic {
    $StartedAt = Get-Date
    $SystemInfo = Get-SDSystemInfo
    $HardwareInfo = Get-SDHardwareInfo
    $NetworkInfo = Get-SDNetworkInfo
    $StorageAnalysis = @(Invoke-SDStorageAnalysis -Hardware $HardwareInfo)
    $FinishedAt = Get-Date

    $Return = [PSCustomObject]@{
        StartedAt = $StartedAt
        FinishedAt = $FinishedAt
        System = $SystemInfo
        Hardware = $HardwareInfo
        Network = $NetworkInfo
        Analysis = [PSCustomObject]@{
            Storage = $StorageAnalysis
        }
        Duration = New-TimeSpan -Start $StartedAt -End $FinishedAt
    }

    $Return
}

function Invoke-SDStorageAnalysis {
    param (
        $Hardware
    )

    $Volumes = $Hardware.Volumes | Sort-Object -Property VolumeLetter

    $Result = foreach ($Volume in $Volumes) {
        Test-SDStorageRule `
            -Value $Volume.VolumeFreeSpacePercent `
            -VolumeLetter $Volume.VolumeLetter
    }

    $Result
}
