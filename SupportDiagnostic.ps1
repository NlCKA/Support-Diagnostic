Import-Module -Name "$PSScriptRoot\SupportDiagnostic.psm1" -Force

# $SystemInfo = Get-SDSystemInfo
# $HardwareInfo = Get-SDHardwareInfo
$NetworkInfo = Get-SDNetworkInfo

# $SystemInfo
# $HardwareInfo.Volumes | Format-Table
$NetworkInfo.Adapters