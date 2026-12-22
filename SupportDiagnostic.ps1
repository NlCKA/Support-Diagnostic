Import-Module -Name "$PSScriptRoot\SupportDiagnostic.psm1" -Force

$Diagnostic = Invoke-SDDiagnostic
# $Diagnostic.Summary | Format-List *

# Export-SDJsonReport -Diagnostic $Diagnostic -Path ".\diagnostic.json"

# $ImportedDiagnostic = Import-SDJsonReport -Path ".\diagnostic.json"
# $ImportedDiagnostic.Summary | Format-List *

# Export-SDTextReport -Diagnostic $Diagnostic -Path ".\diagnostic.txt"

Export-SDHtmlReport -Diagnostic $Diagnostic -Path ".\index.html" -Open