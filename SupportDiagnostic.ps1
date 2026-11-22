Import-Module -Name "$PSScriptRoot\SupportDiagnostic.psm1" -Force

$Diagnostic = Invoke-SDDiagnostic

$Diagnostic.Duration.TotalSeconds
$Diagnostic.System.ComputerName
$Diagnostic.Hardware.ProcessorName
$Diagnostic.Network.Adapters.Count