function Get-SDSystemInfo {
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
    try {
        $OperatingSystem = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    }
    catch {
        Write-Warning "Impossible de recuperer les informations du systeme d'operation : $($_.Exception.Message)"
    }

    if ($null -ne $OperatingSystem -and $null -ne $OperatingSystem.LastBootUpTime) {
        $UpTime = New-TimeSpan -Start $OperatingSystem.LastBootUpTime -End (Get-Date)
    }

    $OperatingSystem.LastBootUpTime.GetType()
    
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

Export-ModuleMember -Function Get-SDSystemInfo