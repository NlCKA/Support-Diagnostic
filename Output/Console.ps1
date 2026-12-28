function Show-SDDiagnostic {
    param (
        $Diagnostic,
        [ValidateSet("Summary", "Detailed")]
        [string]$ViewMode = "Detailed",
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $Analysis = $Diagnostic.Analysis

    $UpTime = Format-SDDuration -Value $Diagnostic.System.UpTime -Localization $Localization

    Write-Host "SUPPORT DIAGNOSTIC — v$(Get-SDVersion)"
    Write-Host("─────────────────────────────────")

    Write-Host "`n[$(Get-SDLocalizedString -Key 'Console.Sections.Summary' -Localization $Localization)]"
    $Summary = Get-SDDiagnosticSummary -Analysis $Analysis
    Write-SDDiagnosticSummary -Summary $Summary -Localization $Localization

    Write-Host "`n[$(Get-SDLocalizedString -Key 'Console.Sections.System' -Localization $Localization)]"
    Write-SDConsoleLine `
        -Label (Get-SDLocalizedString -Key 'Console.Labels.ComputerName' -Localization $Localization) `
        -Value $Diagnostic.System.ComputerName
    Write-SDConsoleLine `
        -Label (Get-SDLocalizedString -Key 'Console.Labels.Windows' -Localization $Localization) `
        -Value $Diagnostic.System.WindowsName
    Write-SDConsoleLine `
        -Label (Get-SDLocalizedString -Key 'Console.Labels.Manufacturer' -Localization $Localization) `
        -Value $Diagnostic.System.Manufacturer
    Write-SDConsoleLine `
        -Label (Get-SDLocalizedString -Key 'Console.Labels.UpTime' -Localization $Localization) `
        -Value $UpTime


    Write-Host "`n[$(Get-SDLocalizedString -Key 'Console.Sections.Hardware' -Localization $Localization)]"
    
    Write-SDAnalysisSection `
        -Title (Get-SDLocalizedString -Key 'Console.Analysis.Memory' -Localization $Localization) `
        -Results @($Analysis.Memory) `
        -ViewMode $ViewMode `
        -Localization $Localization
    
    Write-SDAnalysisSection `
        -Title (Get-SDLocalizedString -Key 'Console.Analysis.Storage' -Localization $Localization) `
        -Results @($Analysis.Storage) `
        -ViewMode $ViewMode `
        -Localization $Localization

    Write-Host "`n[$(Get-SDLocalizedString -Key 'Console.Sections.Services' -Localization $Localization)]"

    Write-SDAnalysisSection `
        -Title (Get-SDLocalizedString -Key 'Console.Analysis.Services' -Localization $Localization) `
        -Results @($Analysis.Services) `
        -ViewMode $ViewMode `
        -Localization $Localization

    Write-Host "`n[$(Get-SDLocalizedString -Key 'Console.Sections.Network' -Localization $Localization)]"
    
    Write-SDAnalysisSection `
        -Title (Get-SDLocalizedString -Key 'Console.Analysis.Network' -Localization $Localization) `
        -Results @($Analysis.Network) `
        -ViewMode $ViewMode `
        -Localization $Localization
    
    Write-SDAnalysisSection `
        -Title (Get-SDLocalizedString -Key 'Console.Analysis.Connectivity' -Localization $Localization) `
        -Results @($Analysis.Connectivity) `
        -ViewMode $ViewMode `
        -Localization $Localization

    Write-Host "`n[$(Get-SDLocalizedString -Key 'Console.Sections.EventLogs' -Localization $Localization)]"

    Write-SDAnalysisSection `
        -Title (Get-SDLocalizedString -Key 'Console.Analysis.EventLogs' -Localization $Localization) `
        -Results @($Analysis.Event) `
        -ViewMode $ViewMode `
        -Localization $Localization
}