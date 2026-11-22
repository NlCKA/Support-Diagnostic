Import-Module -Name "$PSScriptRoot\SupportDiagnostic.psm1" -Force

# $Hardware = Get-SDHardwareInfo
# $NetworkInfo = Get-SDNetworkInfo

# $NetworkInfo.Adapters


# $Hardware.Volumes[0]
$Diagnostic = Invoke-SDDiagnostic
$Output = Show-SDDiagnostic -Diagnostic $Diagnostic

$Output