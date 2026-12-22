function Get-SDHtmlEventDetails {
    param (
        [PSCustomObject]$Diagnostic
    )

    $EventLogs = $Diagnostic.EventLogs

    switch ($EventLogs.CollectionSucceeded) {
        $true { 
            $EventStatusText = "Réussie"
            $EventStatusClass = "status-success"
        }
        $false {
            $EventStatusText = "Échec de la collecte"
            $EventStatusClass = "status-error"
        }
        Default {
            $EventStatusText = "Indéterminé"
            $EventStatusClass = "status-unknown"
        }
    }

    $Replacements = @{
        '{{EVENT_COLLECTION_CLASS}}' = $EventStatusClass
        '{{EVENT_COLLECTION_STATUS}}' = $EventStatusText
        '{{EVENT_HOURS}}' = "$($EventLogs.Hours) heures"
        '{{EVENT_START_TIME}}' = (Format-SDDateTime -Value $EventLogs.StartTime)
        '{{EVENT_COUNT}}' = @($EventLogs.Events).Count
    }

    $Replacements
}

function Format-SDHtmlEventRows {
    param (
        [PSCustomObject]$Diagnostic
    )

    $Events = $Diagnostic.EventLogs.Events

    if (@($Events).Count -eq 0) {

    } else {
        $Rows = foreach ($Event in $Events) {
            $Date = [System.Net.WebUtility]::HtmlEncode(
                (Format-SDDateTime -Value $Event.EventTimeCreation -IncludeSeconds)
            )
            # $LevelText = [System.Net.WebUtility]::HtmlEncode($Event.EventLevelName)
            $LogName = [System.Net.WebUtility]::HtmlEncode($Event.EventLogName)
            $Provider = [System.Net.WebUtility]::HtmlEncode($Event.EventProvider)
            $EventID = [System.Net.WebUtility]::HtmlEncode($Event.EventID)
            $Message = [System.Net.WebUtility]::HtmlEncode($Event.EventMessage)

            switch ($Event.EventLevel) {
                1 { 
                    $LevelText = "Critique"
                    $DotClass = "error"
                }
                2 {
                    $LevelText = "Erreur"
                    $DotClass = "error"
                }
                Default {
                    $LevelText = "Indéterminé"
                    $DotClass = "unknown"
                }
            }

            $StatusClass = "status-$DotClass"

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
            <summary>Afficher le message de l'événement</summary>
            <div class="event-message">$Message</div>
        </details>
    </td>
</tr>
"@
        }
    }
    $Rows
}