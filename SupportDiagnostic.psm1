. "$PSScriptRoot\Collectors\System.ps1"
. "$PSScriptRoot\Collectors\Hardware.ps1"
. "$PSScriptRoot\Collectors\Network.ps1"
. "$PSScriptRoot\Collectors\Services.ps1"
. "$PSScriptRoot\Collectors\EventLogs.ps1"
. "$PSScriptRoot\Core\Diagnostic.ps1" 
# . "$PSScriptRoot\Core\Rules.ps1"
. "$PSScriptRoot\Core\Thresholds.ps1"
. "$PSScriptRoot\Core\Summary.ps1"
. "$PSScriptRoot\Output\Console.ps1" 
. "$PSScriptRoot\Output\Formatting.ps1" 
. "$PSScriptRoot\Output\ConsoleWriter.ps1" 
. "$PSScriptRoot\Output\Grouping.ps1" 

$Rules = Get-ChildItem "$PSScriptRoot\Core\Rules" -Filter "*.ps1" -File
foreach ($Rule in $Rules) {
    . $Rule.FullName
}

Export-ModuleMember -Function Get-SDSystemInfo, Get-SDHardwareInfo, Get-SDNetworkInfo, Invoke-SDDiagnostic, Show-SDDiagnostic
