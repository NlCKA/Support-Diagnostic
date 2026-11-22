function Invoke-SDDiagnostic {
    $StartedAt = Get-Date
    $SystemInfo = Get-SDSystemInfo
    $HardwareInfo = Get-SDHardwareInfo
    $NetworkInfo = Get-SDNetworkInfo
    $FinishedAt = Get-Date

    $Return = [PSCustomObject]@{
        StartedAt = $StartedAt
        FinishedAt = $FinishedAt
        System = $SystemInfo
        Hardware = $HardwareInfo
        Network = $NetworkInfo
        Duration = New-TimeSpan -Start $StartedAt -End $FinishedAt
    }

    $Return
}