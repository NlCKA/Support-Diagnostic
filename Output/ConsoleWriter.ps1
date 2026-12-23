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
        $Results,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )

    $Status = $Results.Status
    $StatusLabel = Format-SDStatusLabel -Value $Status -Localization $Localization
    $Target = Get-SDAnalysisTarget -Result $Results -Localization $Localization
    $Message = Get-SDAnalysisMessage -Result $Results -Localization $Localization
    $FormattedValue = Format-SDAnalysisValue -Result $Results -Localization $Localization
    $Color = Format-SDStatusColor -Value $Status

    Write-Host "[$StatusLabel] " -ForegroundColor $Color -NoNewline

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
        [string]$ViewMode = "Detailed",
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )

    Write-Host "`t[$Title]"

    $FilteredResults = @(
        $Results | Where-Object {
            $ViewMode -eq "Detailed" -or
            $_.Status -in @("Warning", "Error", "Unknown")
        }
    )

    $DisplayResults = @(Merge-SDSkippedResults -Results $FilteredResults -Localization $Localization)

    if ($DisplayResults.Count -gt 0) {
        foreach ($Object in $DisplayResults) {
            Write-Host "`t`t" -NoNewline
            Write-SDAnalysisResult -Results $Object -Localization $Localization
        }
    } elseif ($Results.Count -gt 0) {
        $Message = Get-SDLocalizedString -Key "Console.Analysis.NoAttentionRequired" -Localization $Localization
        Write-Host "`t`t$Message"
    } else {
        $Message = Get-SDLocalizedString -Key "Console.Analysis.NoChecksAvailable" -Localization $Localization
        Write-Host "`t`t$Message"
    }
     
}

function Write-SDDiagnosticSummary {
    param (
        $Summary,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    foreach ($Property in $Summary.PSObject.Properties) {
        $Color = Format-SDStatusColor -Value $Property.Name
        $Label = if ($Property.Name -eq "Total") {
            Get-SDLocalizedString -Key "Console.Labels.Total" -Localization $Localization
        } else {
            Format-SDStatusLabel -Value $Property.Name -Localization $Localization
        }
        Write-SDConsoleLine -Label $Label -Value $Property.Value -Color $Color
    }
}