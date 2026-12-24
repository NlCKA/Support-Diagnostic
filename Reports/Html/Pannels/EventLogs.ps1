function Get-SDHtmlEventDetails {
    param (
        [PSCustomObject]$Diagnostic,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )

    $EventLogs = $Diagnostic.EventLogs

    switch ($EventLogs.CollectionSucceeded) {
        $true { 
            $EventStatusText = Get-SDLocalizedString -Key 'HtmlReport.EventLogs.Collection.Succeeded' -Localization $Localization
            $EventStatusClass = "status-success"
        }
        $false {
            $EventStatusText = Get-SDLocalizedString -Key 'HtmlReport.EventLogs.Collection.Failed' -Localization $Localization
            $EventStatusClass = "status-error"
        }
        Default {
            $EventStatusText = Get-SDLocalizedString -Key 'Common.Unknown' -Localization $Localization
            $EventStatusClass = "status-unknown"
        }
    }

    $Replacements = @{
        '{{EVENT_COLLECTION_CLASS}}' = $EventStatusClass
        '{{EVENT_COLLECTION_STATUS}}' = $EventStatusText
        '{{EVENT_HOURS}}' = (Format-SDCount -Value $EventLogs.Hours -UnitKey 'Units.Hour' -Localization $Localization)
        '{{EVENT_START_TIME}}' = (Format-SDDateTime -Value $EventLogs.StartTime -Localization $Localization)
        '{{EVENT_COUNT}}' = @(
                $EventLogs.Events | Where-Object { $null -ne $_ }
            ).Count
    }

    $Replacements
}

function Format-SDHtmlEventRows {
    param (
        [PSCustomObject]$Diagnostic,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )

    $Events = @(
        $Diagnostic.EventLogs.Events |
            Where-Object { $null -ne $_ }
    )

    if (@($Events).Count -eq 0) {
        $EmptyMessage = Get-SDLocalizedString -Key 'HtmlReport.Messages.NoEvents' -Localization $Localization
        $EmptyMessage = [System.Net.WebUtility]::HtmlEncode($EmptyMessage)
        $Rows = @"
<tr>
    <td colspan="5" class="empty-state">
        $EmptyMessage
    </td>
</tr>
"@
    } else {
        $ShowMessageLabel = Get-SDLocalizedString -Key 'HtmlReport.EventLogs.Labels.ShowMessage' -Localization $Localization
        $ShowMessageLabel = [System.Net.WebUtility]::HtmlEncode($ShowMessageLabel)

        $Rows = foreach ($EventRecord  in $Events) {
            $Date = Format-SDDateTime -Value $EventRecord.EventTimeCreation -IncludeSeconds -Localization $Localization
            $LogName = $EventRecord.EventLogName
            $Provider = $EventRecord.EventProvider
            $EventID = $EventRecord.EventID
            $Message = $EventRecord.EventMessage

            switch ($EventRecord.EventLevel) {
                1 { 
                    $LevelText = Get-SDLocalizedString -Key 'HtmlReport.EventLogs.Levels.Critical' -Localization $Localization
                    $DotClass = "error"
                }
                2 {
                    $LevelText = Get-SDLocalizedString -Key 'HtmlReport.EventLogs.Levels.Error' -Localization $Localization
                    $DotClass = "error"
                }
                Default {
                    $LevelText = Get-SDLocalizedString -Key 'Common.Unknown' -Localization $Localization
                    $DotClass = "unknown"
                }
            }

            $StatusClass = "status-$DotClass"

            $Date = [System.Net.WebUtility]::HtmlEncode($Date)
            $LevelText = [System.Net.WebUtility]::HtmlEncode($LevelText)
            $LogName = [System.Net.WebUtility]::HtmlEncode($LogName)
            $Provider = [System.Net.WebUtility]::HtmlEncode($Provider)
            $EventID = [System.Net.WebUtility]::HtmlEncode($EventID)
            $Message = [System.Net.WebUtility]::HtmlEncode($Message)

            @"
<tr>
    <td>$Date</td>
    <td>
        <div class="table-status $StatusClass">
            <span class="legend-dot $DotClass"></span>
            <span>$LevelText</span>
        </div>
    </td>
    <td>$LogName</td>
    <td>$Provider</td>
    <td>$EventID</td>
</tr>

<tr class="event-message-row">
    <td colspan="5">
        <details class="event-details">
            <summary>$ShowMessageLabel</summary>
            <div class="event-message">$Message</div>
        </details>
    </td>
</tr>
"@
        }
    }
    $Rows -join "`n"
}