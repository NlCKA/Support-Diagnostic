function Get-SDEventLogInfo {
    param (
        [int]$Hours = 24
    )
    $Date = (Get-Date) -  (New-TimeSpan -Hours $Hours)
    $EventRes = Get-WinEvent -FilterHashtable @{ LogName=@('System', 'Application'); Level=@(1, 2); StartTime=$Date }

    $EventRes
    # Write-Host $Time
}

Get-SDEventLogInfo