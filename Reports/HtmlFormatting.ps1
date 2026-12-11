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

    $GlobalStatus = Get-SDHtmlGlobalStatus -Summary $Summary
    $AttentionSection = Format-SDHtmlAttentionSection -Diagnostic $Diagnostic

    $Replacements  = @{
        '{{COMPUTER_NAME}}' = $ComputerName
        '{{WINDOWS_NAME}}' = $WindowsName
        '{{REPORT_DATE}}' = $ReportDate.ToString(
            "dd/MM/yyyy HH:mm",
            [System.Globalization.CultureInfo]::GetCultureInfo("fr-FR")
        )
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
    }

    foreach ($Key in $Replacements.Keys) {
        $Value = [System.Net.WebUtility]::HtmlEncode([string]$Replacements[$Key])
        $Templates = $Templates.Replace($Key, $Value)
    }

    $Templates = $Templates.Replace(
        '{{ATTENTION_ROWS}}',
        $AttentionSection.Rows
    
    )
    $Templates
}

function Get-SDHtmlGlobalStatus {
    param (
        $Summary
    )

    if ($Summary.Error -gt 0) {
        $Message = "Erreur détectée"
        $CssClass = "status-error"
    } elseif ($Summary.Warning -gt 0) {
        $Message = "Attention requise"
        $CssClass = "status-warning"
    } elseif ($Summary.Unknown -gt 0) {
        $Message = "Diagnostic incomplet"
        $CssClass = "status-unknown"
    } elseif ($Summary.OK -gt 0) {
        $Message = "Aucun problème détecté"
        $CssClass = "status-success"
    } else {
        $Message = "Diagnostic incomplet"
        $CssClass = "status-unknown"
    }
    [PSCustomObject]@{
        Message = $Message
        CssClass = $CssClass 
    }
}

function Format-SDHtmlAttentionSection {
    param (
        [PSCustomObject]$Diagnostic
    )

    $AttentionResults = @(
        $Diagnostic.Analysis.PSObject.Properties | 
        ForEach-Object { $_.Value } |
        Where-Object { $_.Status -in @("Warning", "Error", "Unknown")})
    if ($AttentionResults.Count -eq 0) {
        $Rows = @"
<tr>
    <td colspan="4" class="empty-state">
        Aucun point d'attention détecté.
    </td>
</tr>
"@
    } else {

        $Rows = foreach ($Result in $AttentionResults) {
            $ResVal = Format-SDAnalysisValue -Result $Result
            if ([string]::IsNullOrWhiteSpace($ResVal)) {
                $ResVal = '—'
            }
            $Target = [System.Net.WebUtility]::HtmlEncode($Result.Target)
            $Message = [System.Net.WebUtility]::HtmlEncode($Result.Message)
            $Value = [System.Net.WebUtility]::HtmlEncode($ResVal)
    
            switch ($Result.Status) {
                "Warning" { 
                    $StatusText = "Avertissement" 
                    $StatusClass = "status-warning" 
                    $DotClass = "warning" 
                }
                "Error" { 
                    $StatusText = "Erreur" 
                    $StatusClass = "status-error" 
                    $DotClass = "error" 
                }
                Default { 
                    $StatusText = "Indéterminé" 
                    $StatusClass = "status-unknown" 
                    $DotClass = "unknown" 
            }
            }
            @"
<tr>
    <td>
        <div class="table-status $StatusClass">
            <span class="legend-dot $DotClass"></span>
            <span>$StatusText</span>
        </div>
    </td>
    <td>$Target</td>
    <td>$Message</td>
    <td>$Value</td>
</tr>
"@
        }
    }


    [PSCustomObject]@{
        Rows = $Rows -join "`n"
        Count = $AttentionResults.Count
    }
}
