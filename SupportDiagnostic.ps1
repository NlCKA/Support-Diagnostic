Import-Module -Name "$PSScriptRoot\SupportDiagnostic.psm1" -Force

# $Hardware = Get-SDHardwareInfo
# $NetworkInfo = Get-SDNetworkInfo

# $Hardware.Volumes[0]
$Diagnostic = Invoke-SDDiagnostic
# $NetworkInfo = Get-SDNetworkInfo

# Get-SDGatewayConnectivity -NetworkInfo $NetworkInfo

# Get-SDDNSConnectivity
# Get-SDInternetConnectivity -Destination "1.1.1.1"

# # $Diagnostic.Hardware
# # $Diagnostic.Analysis.Storage
# # $Diagnostic.Analysis.Memory
# $Diagnostic.Analysis.Network |
#     Format-Table ID, Target, Status, Message -AutoSize

# Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode "Summary"
# Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode "Detailed"

Export-SDJsonReport -Diagnostic $Diagnostic -Path ".\diagnostic.json"

Get-Content .\diagnostic.json -Raw | ConvertFrom-Json