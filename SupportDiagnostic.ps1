[CmdletBinding()]
param(
    [ValidateSet('Detailed', 'Summary')]
    [string]    $ViewMode = 'Detailed',

    [ValidateSet('Html', 'Json', 'Txt')]
    [string[]]  $OutputFormat,

    [string]    $OutputPath = ".",

    [switch]    $OpenReport
)

Import-Module -Name "$PSScriptRoot\SupportDiagnostic.psm1" -Force

function Export-SDReports {
    param (
        [PSCustomObject]$Diagnostic,
        [string[]]$OutputFormat,
        [string]$OutputPath,
        [switch]$OpenReport
    )
    $Date = $Diagnostic.StartedAt.ToString("yyyy-MM-dd_HH-mm-ss")
    $FileName = "diagnostic_${Date}" 
    foreach ($Output in $OutputFormat) {
        try {
            switch ($Output) {
                'Json' { Export-SDJsonReport -Diagnostic $Diagnostic -Path (Join-Path $OutputPath "$FileName.json") -ErrorAction Stop }
                'Txt'  { Export-SDTextReport -Diagnostic $Diagnostic -Path (Join-Path $OutputPath "$FileName.txt") -ErrorAction Stop }
                'Html' { Export-SDHtmlReport -Diagnostic $Diagnostic -Path (Join-Path $OutputPath "$FileName.html") -Open:$OpenReport  -ErrorAction Stop}
            }
        }
        catch {
            Write-Warning "Impossible d'exporter le rapport ${Output} : $($_.Exception.Message)"
        }
    }
}

if ($OpenReport -and $OutputFormat -notcontains "Html") {
    throw "Le paramètre -OpenReport nécessite le format d'export Html."
}




if ($OutputFormat) {
    if (-not (Test-Path -LiteralPath $OutputPath -PathType Container)) {
        if (Test-Path -LiteralPath $OutputPath -PathType Leaf) {
            throw "Le chemin de destination ne correspond pas à un répertoire."
        }

        try {
            New-Item -ItemType Directory -Path $OutputPath -ErrorAction Stop | Out-Null
        }
        catch {
            throw "Impossible de créer le répertoire de destination : $($_.Exception.Message)"
        }
    }
}

$Diagnostic = Invoke-SDDiagnostic
Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode $ViewMode

if ($OutputFormat) {
    Export-SDReports -Diagnostic $Diagnostic -OutputFormat $OutputFormat -OutputPath $OutputPath -OpenReport:$OpenReport
}


