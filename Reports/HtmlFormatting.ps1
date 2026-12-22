function Format-SDHtmlReport {
    param (
        [parameter(Mandatory=$true)]
        [PSCustomObject]$Diagnostic
    )
    $HtmlPath = Join-Path -Path $PSScriptRoot -ChildPath 'Templates\index.html'

    $Templates = Get-Content -Raw -Encoding UTF8 -Path $HtmlPath -ErrorAction Stop

    $ComputerName = $Diagnostic.System.ComputerName
    $WindowsName = $Diagnostic.System.WindowsName
    $ReportDate = $Diagnostic.StartedAt
    $Summary = $Diagnostic.Summary

    $HardwareResults =  @($Diagnostic.Analysis.Memory) +
                        @($Diagnostic.Analysis.Storage)
    $NetworkResults = @($Diagnostic.Analysis.Network) +
                  @($Diagnostic.Analysis.Connectivity)
    $ServicesAnalysisRows = Format-SDHtmlAnalysisRows `
        -Results $Diagnostic.Analysis.Services

    $GlobalStatus = Get-SDHtmlGlobalStatus -Summary $Summary
    $AttentionSection = Format-SDHtmlAttentionSection -Diagnostic $Diagnostic
    $StorageSection = Format-SDHtmlStorageRows -Diagnostic $Diagnostic
    $HardwareSection = Format-SDHtmlAnalysisRows -Results $HardwareResults
    $NetworkSection = Format-SDHtmlNetworkInterfaces -Diagnostic $Diagnostic
    $ConnectivitySection = Format-SDHtmlConnectivityRows -Diagnostic $Diagnostic
    $NetworkAnalysisRows = Format-SDHtmlAnalysisRows -Results $NetworkResults
    $ServiceSection = Format-SDHtmlServicesRows -Diagnostic $Diagnostic
    $EventLogsSection = Format-SDHtmlEventRows -Diagnostic $Diagnostic
    $EventAnalysisRows = Format-SDHtmlAnalysisRows -Results $Diagnostic.Analysis.Event

    $Replacements  = @{
        '{{COMPUTER_NAME}}' = $ComputerName
        '{{WINDOWS_NAME}}' = $WindowsName
        '{{REPORT_DATE}}' = Format-SDDateTime -Value $ReportDate
        '{{GLOBAL_STATUS_TEXT}}' = $GlobalStatus.Message
        '{{GLOBAL_STATUS_CLASS}}' = $GlobalStatus.CssClass
        '{{SUMMARY_OK}}' = $Summary.OK
        '{{SUMMARY_WARNING}}' = $Summary.Warning
        '{{SUMMARY_ERROR}}' = $Summary.Error
        '{{SUMMARY_SKIPPED}}' = $Summary.Skipped
        '{{SUMMARY_UNKNOWN}}' = $Summary.Unknown
        '{{SUMMARY_INFO}}' = $Summary.Info
        '{{SUMMARY_TOTAL}}' = $Summary.Total
        '{{DIAGNOSTIC_SUMMARY}}' = (Format-SDDuration -Value $Diagnostic.Duration)
        '{{ATTENTION_COUNT}}' = $AttentionSection.Count
        '{{SUMMARY_TOTAL_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Total -Singular "contrôle" -Plural "contrôles")
        '{{SUMMARY_WARNING_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Warning -Singular "avertissement" -Plural "avertissements")
        '{{SUMMARY_ERROR_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Error -Singular "erreur" -Plural "erreurs")
        '{{ATTENTION_COUNT_TEXT}}' = (Format-SDCount -Value $AttentionSection.Count -Singular "résultat" -Plural "résultats")
        '{{SUMMARY_OK_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.OK -Singular "conforme" -Plural "conformes")
        '{{SUMMARY_SKIPPED_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Skipped -Singular "ignoré" -Plural "ignorés")
        '{{SUMMARY_UNKNOWN_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Unknown -Singular "indéterminé" -Plural "indéterminés")
        '{{SUMMARY_INFO_TEXT}}' = (Format-SDCount -Value $Diagnostic.Summary.Info -Singular "information" -Plural "informations")
    }

    $Replacements += (Get-SDHtmlHardwareOverview -Diagnostic $Diagnostic)
    $Replacements += (Get-SDHtmlConnectivityOverview -Diagnostic $Diagnostic)
    $Replacements += (Get-SDHtmlSystemDetails -Diagnostic $Diagnostic)
    $Replacements += (Get-SDHtmlHardwareDetails -Diagnostic $Diagnostic)
    $Replacements += (Get-SDHtmlEventDetails -Diagnostic $Diagnostic)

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