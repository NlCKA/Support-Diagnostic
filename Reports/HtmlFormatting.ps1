function Format-SDHtmlReport {
    param (
        [parameter(Mandatory=$true)]
        [PSCustomObject]$Diagnostic,
        [PSCustomObject]$Localization = (Get-SDLocalization),
        [ValidateSet('Auto', 'Light', 'Dark')]
        [string]$Theme = 'Auto'
    )
    $HtmlPath = Join-Path -Path $PSScriptRoot -ChildPath 'Templates\index.html'             # Get template file path

    $Templates = Get-Content -Raw -Encoding UTF8 -Path $HtmlPath -ErrorAction Stop          # Import file as text
    $Templates = Resolve-SDHtmlTranslations -Html $Templates -Localization $Localization    # Apply translation to the html file

    $ComputerName = $Diagnostic.System.ComputerName
    $WindowsName = $Diagnostic.System.WindowsName
    $ReportDate = $Diagnostic.StartedAt
    $Summary = $Diagnostic.Summary

    $HardwareResults =  @($Diagnostic.Analysis.Memory) +
                        @($Diagnostic.Analysis.Storage)
    $NetworkResults = @($Diagnostic.Analysis.Network) +
                  @($Diagnostic.Analysis.Connectivity)
    $ServicesAnalysisRows = Format-SDHtmlAnalysisRows `
        -Results $Diagnostic.Analysis.Services `
        -Localization $Localization

    $GlobalStatus = Get-SDHtmlGlobalStatus -Summary $Summary -Localization $Localization
    $AttentionSection = Format-SDHtmlAttentionSection -Diagnostic $Diagnostic -Localization $Localization
    $StorageSection = Format-SDHtmlStorageRows -Diagnostic $Diagnostic -Localization $Localization
    $HardwareSection = Format-SDHtmlAnalysisRows -Results $HardwareResults -Localization $Localization
    $NetworkSection = Format-SDHtmlNetworkInterfaces -Diagnostic $Diagnostic -Localization $Localization
    $ConnectivitySection = Format-SDHtmlConnectivityRows -Diagnostic $Diagnostic -Localization $Localization
    $NetworkAnalysisRows = Format-SDHtmlAnalysisRows -Results $NetworkResults -Localization $Localization
    $ServiceSection = Format-SDHtmlServicesRows -Diagnostic $Diagnostic -Localization $Localization
    $EventLogsSection = Format-SDHtmlEventRows -Diagnostic $Diagnostic -Localization $Localization
    $EventAnalysisRows = Format-SDHtmlAnalysisRows -Results $Diagnostic.Analysis.Event -Localization $Localization

    $Replacements  = @{
        '{{REPORT_LANGUAGE}}' = $Localization.Language
        '{{COMPUTER_NAME}}' = $ComputerName
        '{{WINDOWS_NAME}}' = $WindowsName
        '{{REPORT_DATE}}' = Format-SDDateTime -Value $ReportDate  -Localization $Localization
        '{{GLOBAL_STATUS_TEXT}}' = $GlobalStatus.Message
        '{{GLOBAL_STATUS_CLASS}}' = $GlobalStatus.CssClass
        '{{SUMMARY_OK}}' = $Summary.OK
        '{{SUMMARY_WARNING}}' = $Summary.Warning
        '{{SUMMARY_ERROR}}' = $Summary.Error
        '{{SUMMARY_SKIPPED}}' = $Summary.Skipped
        '{{SUMMARY_UNKNOWN}}' = $Summary.Unknown
        '{{SUMMARY_INFO}}' = $Summary.Info
        '{{SUMMARY_TOTAL}}' = $Summary.Total
        '{{DIAGNOSTIC_SUMMARY}}' = (Format-SDDuration -Value $Diagnostic.Duration -Localization $Localization)
        '{{ATTENTION_COUNT}}' = $AttentionSection.Count
        '{{SUMMARY_TOTAL_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Total -UnitKey 'Units.Check' -Localization $Localization)
        '{{SUMMARY_WARNING_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Warning -UnitKey 'Units.Warning' -Localization $Localization)
        '{{SUMMARY_ERROR_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Error -UnitKey 'Units.Error' -Localization $Localization)
        '{{ATTENTION_COUNT_TEXT}}' = (Format-SDCount -Value $AttentionSection.Count -UnitKey 'Units.Result' -Localization $Localization)
        '{{SUMMARY_OK_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.OK -UnitKey 'Units.SuccessfulCheck' -Localization $Localization)
        '{{SUMMARY_SKIPPED_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Skipped -UnitKey 'Units.SkippedCheck' -Localization $Localization)
        '{{SUMMARY_UNKNOWN_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Unknown -UnitKey 'Units.UnknownCheck' -Localization $Localization)
        '{{SUMMARY_INFO_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Info -UnitKey 'Units.Information' -Localization $Localization)
        '{{REPORT_THEME}}' = $Theme.ToLowerInvariant()
        '{{REPORT_VERSION}}' = (Get-SDVersion)
    }

    $Replacements += (Get-SDHtmlHardwareOverview -Diagnostic $Diagnostic -Localization $Localization)
    $Replacements += (Get-SDHtmlConnectivityOverview -Diagnostic $Diagnostic -Localization $Localization)
    $Replacements += (Get-SDHtmlSystemDetails -Diagnostic $Diagnostic -Localization $Localization)
    $Replacements += (Get-SDHtmlHardwareDetails -Diagnostic $Diagnostic -Localization $Localization)
    $Replacements += (Get-SDHtmlEventDetails -Diagnostic $Diagnostic -Localization $Localization)

    foreach ($Key in $Replacements.Keys) {
        $Value = [System.Net.WebUtility]::HtmlEncode([string]$Replacements[$Key])
        $Templates = $Templates.Replace($Key, $Value)
    }

    $Templates = $Templates.Replace(
        '{{ATTENTION_ROWS}}',
        $AttentionSection.Rows
    
    )
    $Templates = $Templates.Replace(
        '{{STORAGE_ROWS}}',
        $StorageSection.Rows
    )
    $Templates = $Templates.Replace(
        '{{HARDWARE_ANALYSIS_ROWS}}',
        $HardwareSection
    )

    $Templates = $Templates.Replace(
        '{{NETWORK_INTERFACES}}',
        $NetworkSection
    )

    $Templates = $Templates.Replace(
        '{{CONNECTIVITY_ROWS}}',
        $ConnectivitySection
    )

    $Templates = $Templates.Replace(
        '{{NETWORK_ANALYSIS_ROWS}}',
        $NetworkAnalysisRows
    )

    $Templates = $Templates.Replace(
        '{{SERVICES_ROWS}}',
        $ServiceSection
    )

    $Templates = $Templates.Replace(
        '{{SERVICES_ANALYSIS_ROWS}}',
        $ServicesAnalysisRows 
    )

    $Templates = $Templates.Replace(
        '{{EVENT_ROWS}}',
        $EventLogsSection
    )

    $Templates = $Templates.Replace(
        '{{EVENT_ANALYSIS_ROWS}}',
        $EventAnalysisRows
    )

    $Templates = Add-SDHtmlAssets -Html $Templates
    $Templates
}