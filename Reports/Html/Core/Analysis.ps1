function Format-SDHtmlAnalysisRows {
    param (
        [object[]]$Results
    )

    if (@($Results).Count -eq 0) {
        $Rows = @"
<tr>
    <td colspan="4" class="empty-state">
        Aucun résultat d'analyse disponible.
    </td>
</tr>
"@
    } else {
        $Rows = foreach($Result in $Results) {
            $DotClass = Get-SDHtmlStatusClass -Status $Result.Status
            $StatusClass = "status-$DotClass"    
            
            $Target = [System.Net.WebUtility]::HtmlEncode([string]$Result.Target)
            $Message = [System.Net.WebUtility]::HtmlEncode([string]$Result.Message)
            $Value = [System.Net.WebUtility]::HtmlEncode((Format-SDAnalysisValue -Result $Result))

            if ([string]::IsNullOrWhiteSpace($Value)) {
                $Value = '—'
            }

            @"
    <tr>
        <td>
            <div class="table-status $StatusClass">
                <span class="legend-dot $DotClass"></span>
                <span>$(Format-SDStatusLabel -Value $Result.Status)</span>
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