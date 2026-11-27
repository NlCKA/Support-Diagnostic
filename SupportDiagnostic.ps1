Import-Module -Name "$PSScriptRoot\SupportDiagnostic.psm1" -Force

# $Hardware = Get-SDHardwareInfo
# $NetworkInfo = Get-SDNetworkInfo

# $NetworkInfo.Adapters


# $Hardware.Volumes[0]
$Diagnostic = Invoke-SDDiagnostic

# # $Diagnostic.Hardware
# # $Diagnostic.Analysis.Storage
# # $Diagnostic.Analysis.Memory
# $network = $Diagnostic.Analysis.Network
# $network | Format-Table Target, Status, Value, Message

$Output = Show-SDDiagnostic -Diagnostic $Diagnostic

$Output