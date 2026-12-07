function Write-SDConsoleLine {
    param (
        [string]$Label,
        $Value,
        [string]$Color = "White"
    )
    if ($null -eq $Value) {
        $Value = "Indisponible"
    }
    if ($null -eq $Color) {
        $Color = 'White'
    }

    Write-Host("{0,-20} : {1}" -f $Label, $Value) -ForegroundColor $Color
}

function Write-SDAnalysisResult {
    param (
        $Results,
        [ValidateSet("Summary", "Detailed")][string]$Mode
    )
    $Status = $Results.Status
    $Target = $Results.Target
    $Message = $Results.Message
    if (-not [string]::IsNullOrWhiteSpace($Results.Value)) {
        $Value = $Results.Value
        if ($Results.Unit -eq '%') {
            $FormattedTarget = Format-SDPercentage -Value $Results.Value
        } elseif (-not [string]::IsNullOrWhiteSpace($Results.Unit)) {
            $FormattedTarget = "$Value $($Results.Unit)"
        } 
        else {
            $FormattedTarget = "$Value"
        }
    } else {
        $FormattedTarget = $null
    }

    
    $Color = Format-SDStatusColor -Value $Results.Status
        Write-Host "[$Status] " -ForegroundColor $Color -NoNewline
        if ($null -ne $FormattedTarget) {
            Write-Host "$Target - $Message ($FormattedTarget)"
        } else {
            Write-Host "$Target - $Message"
        }
}
    
function Write-SDAnalysisSection {
    param (
        [string]$Title,
        [array]$Results,
        [ValidateSet("Summary", "Detailed")]
        [string]$ViewMode = "Detailed"
    )

    Write-Host "`t[$Title]"

    $FilteredResults = @(
        $Results | Where-Object {
            $ViewMode -eq "Detailed" -or
            $_.Status -in @("Warning", "Error", "Unknown")
        }
    )

    $DisplayResults = @(Merge-SDSkippedResults -Results $FilteredResults)

    if ($DisplayResults.Count -gt 0) {
        foreach ($Object in $DisplayResults) {
            Write-Host "`t`t" -NoNewline
            Write-SDAnalysisResult -Result $Object
        }
    } elseif ($Results.Count -gt 0) {
        Write-Host "`t`tAucun résultat nécessitant une attention"
    } else {
        Write-Host "`t`tAucun contrôle disponible"
    }
     
}

function Write-SDDiagnosticSummary {
    param (
        $Summary
    )
    foreach ($Property in $Summary.PSObject.Properties) {
        $Color = Format-SDStatusColor -Value $Property.Name
        Write-SDConsoleLine -Label $Property.Name -Value $Property.Value -Color $Color
    }
}

# $Diagnostic = 
# $Summary = Get-SDDiagnosticSummary -Analysis $Diagnostic.Analysis

# Write-SDAnalysisResult -Results $Diagnostic.Hardware.UsedMemory

# # Write-Host($Summary)

# Write-SDDiagnosticSummary -Summary $Summary