Import-Module -Name "$PSScriptRoot\SupportDiagnostic.psm1" -Force

<#$SystemInfo = Get-SDSystemInfo#>
$HardwareInfo = Get-SDHardwareInfo

<#$SystemInfo#>
$HardwareInfo.Volumes | Measure-Object