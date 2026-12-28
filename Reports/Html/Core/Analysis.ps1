function Format-SDHtmlAnalysisRows {
    param (
        [object[]]$Results,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    
    $Results = @($Results | Where-Object { $null -ne $_ })

    if (@($Results).Count -eq 0) {
        $EmptyMessage = Get-SDLocalizedString `
            -Key 'HtmlReport.Messages.NoAnalysisResults' `
            -Localization $Localization

        $EmptyMessage = [System.Net.WebUtility]::HtmlEncode($EmptyMessage)
        $Rows = @"
<tr>
    <td colspan="4" class="empty-state">
        $EmptyMessage
    </td>
</tr>
"@
    } else {
        $Rows = foreach($Result in $Results) {
            $Status = Format-SDStatusLabel -Value $Result.Status -Localization $Localization
            $Target = Get-SDAnalysisTarget -Result $Result -Localization $Localization
            $Message = Get-SDAnalysisMessage -Result $Result -Localization $Localization
            $Value = Format-SDAnalysisValue -Result $Result -Localization $Localization

            $Target = [System.Net.WebUtility]::HtmlEncode([string]$Target)
            $Message = [System.Net.WebUtility]::HtmlEncode([string]$Message)
            $Status = [System.Net.WebUtility]::HtmlEncode($Status)
            $Value = [System.Net.WebUtility]::HtmlEncode($Value)

            $DotClass = Get-SDHtmlStatusClass -Status $Result.Status
            $StatusClass = "status-$DotClass"    

            if ([string]::IsNullOrWhiteSpace($Value)) {
                $Value = '—'
            }

            @"
    <tr>
        <td>
            <div class="table-status $StatusClass">
                <span class="legend-dot $DotClass"></span>
                <span>$Status</span>
            </div>   
        </td>
        <td>$Target</td>
        <td>$Message</td>
        <td>$Value</td>
    </tr>
"@
        }
    }

    $Rows -join "`n"
    
}