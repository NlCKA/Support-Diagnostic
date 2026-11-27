Import-Module -Name "$PSScriptRoot\SupportDiagnostic.psm1" -Force

# $Hardware = Get-SDHardwareInfo
# $NetworkInfo = Get-SDNetworkInfo

# $Hardware.Volumes[0]
$Diagnostic = Invoke-SDDiagnostic

# # $Diagnostic.Hardware
# # $Diagnostic.Analysis.Storage
# # $Diagnostic.Analysis.Memory
$Diagnostic.Analysis.Network |
    Format-Table ID, Target, Status, Message -AutoSize

# $Output = Show-SDDiagnostic -Diagnostic $Diagnostic

# $Output