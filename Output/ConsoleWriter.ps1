function Write-SDConsoleLine {
    param (
        [string]$Label,
        $Value,
        [string]$Color = "White"
    )
    if ([string]::IsNullOrWhiteSpace([string]$Value)) {
        $Value = "—"
    }
    if ($null -eq $Color) {
        $Color = 'White'
    }

    Write-Host("{0,-20} : {1}" -f $Label, $Value) -ForegroundColor $Color
}

function Write-SDAnalysisResult {
    param (
        $Results
    )

    $Status = $Results.Status
    $Target = $Results.Target
    $Message = $Results.Message
    $FormattedValue = Format-SDAnalysisValue -Result $Results
    $Color = Format-SDStatusColor -Value $Status

    Write-Host "[$(Format-SDStatusLabel -Value $Status)] " -ForegroundColor $Color -NoNewline

    if ($FormattedValue -ne "—") {
        Write-Host "$Target - $Message ($FormattedValue)"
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
            Write-SDAnalysisResult -Results $Object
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
        $Label = if ($Property.Name -eq "Total") {
            "Total"
        } else {
            Format-SDStatusLabel -Value $Property.Name
        }
        Write-SDConsoleLine -Label $Label -Value $Property.Value -Color $Color
    }
}

# $Diagnostic = 
# $Summary = Get-SDDiagnosticSummary -Analysis $Diagnostic.Analysis

# Write-SDAnalysisResult -Results $Diagnostic.Hardware.UsedMemory

# # Write-Host($Summary)

# Write-SDDiagnosticSummary -Summary $Summary