. "$PSScriptRoot\Collectors\System.ps1"
. "$PSScriptRoot\Collectors\Hardware.ps1"
. "$PSScriptRoot\Collectors\Network.ps1"

Export-ModuleMember -Function Get-SDSystemInfo, Get-SDHardwareInfo, Get-SDNetworkInfo
