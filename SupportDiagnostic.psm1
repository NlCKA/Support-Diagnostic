# Load collectors
$Collectors = Get-ChildItem "$PSScriptRoot\Collectors" -Filter "*.ps1" -File
foreach ($Collector in $Collectors) {
    . $Collector.FullName
}
# Load core helpers
. "$PSScriptRoot\Core\Thresholds.ps1"
. "$PSScriptRoot\Core\Summary.ps1"
# Load diagnostic rules
$Rules = Get-ChildItem "$PSScriptRoot\Core\Rules" -Filter "*.ps1" -File 
foreach ($Rule in $Rules) {
    . $Rule.FullName
}
# Load diagnostic engine
. "$PSScriptRoot\Core\Diagnostic.ps1"
. "$PSScriptRoot\Core\Result.ps1"
. "$PSScriptRoot\Core\Version.ps1"

# Load output components
. "$PSScriptRoot\Output\Formatting.ps1" 
. "$PSScriptRoot\Output\Grouping.ps1" 
. "$PSScriptRoot\Output\ConsoleWriter.ps1" 
. "$PSScriptRoot\Output\Console.ps1" 

# Load translation components
. "$PSScriptRoot\Localization\Localization.ps1"

. "$PSScriptRoot\Configuration\Parser.ps1"
. "$PSScriptRoot\Configuration\Schema.ps1"
. "$PSScriptRoot\Configuration\Validation.ps1"
. "$PSScriptRoot\Configuration\Configuration.ps1"

#Load reports components
$Reports = Get-ChildItem "$PSScriptRoot\Reports" -Filter "*.ps1" -File -Recurse
foreach ($Report in $Reports) {
    . $Report.FullName
}

# Define public functions
$PublicFunctions = @(
    "Get-SDSystemInfo"
    "Get-SDHardwareInfo"
    "Get-SDNetworkInfo"
    "Get-SDServiceInfo"
    "Get-SDEventLogInfo"
    "Invoke-SDDiagnostic"
    "Show-SDDiagnostic"
    "Get-SDGatewayConnectivity"
    "Get-SDInternetConnectivity"
    "Get-SDDNSConnectivity"
    "Export-SDJsonReport"
    "Import-SDJsonReport"
    "Copy-SDTextReport"
    "Export-SDTextReport"
    "Format-SDHtmlReport"
    "Export-SDHtmlReport"
    "Get-SDConfiguration",
    "Get-SDAvailableLanguages",
    "Get-SDLocalization",
    "Get-SDLocalizedString"
    "Resolve-SDLanguage"
)

# Export public functions
Export-ModuleMember -Function $PublicFunctions
