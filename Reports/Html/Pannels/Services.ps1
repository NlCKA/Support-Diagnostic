function Format-SDHtmlServicesRows {
    param (
        [PSCustomObject]$Diagnostic
    )

    $Services = $Diagnostic.Services.Services

    if (@($Services).Count -eq 0) {
        $Rows = @"
<tr>
    <td colspan="5" class="empty-state">
        Aucune information sur les services disponible.
    </td>
</tr>
"@
    } else {
        $Rows = foreach ($Service in $Services) {
            $ServiceDisplayName = [System.Net.WebUtility]::HtmlEncode($Service.ServiceDisplayName)
            $ServiceName = [System.Net.WebUtility]::HtmlEncode($Service.ServiceName)
            $ServiceStartMode = switch ($Service.ServiceStartMode) {
                "Auto" { "Automatique" }
                "Manual" { "Manuel" }
                "Disabled" { "Désactivé" }
                Default    { "Indéterminé" }
            }
            if ($Service.ServiceProcessId -eq 0) {
                $ServiceProcessID = "—"
            } else {
                $ServiceProcessID = [System.Net.WebUtility]::HtmlEncode($Service.ServiceProcessId)
            }
            
            $ServiceStatus = [System.Net.WebUtility]::HtmlEncode($Service.ServiceState)

            switch ($ServiceStatus) {
                "Running" {
                    $DotClass = "success"
                    $ServiceStatusText = "En cours"
                }
                "Stopped" {
                    $DotClass = "unknown"
                    $ServiceStatusText = "Arrêté"
                }
                "Paused" {
                    $DotClass = "info"
                    $ServiceStatusText = "En pause"
                }
                Default {
                    $DotClass = "unknown"
                    $ServiceStatusText = "Indéterminé"
                }

            }
            $StatusClass = "status-$DotClass"

            @"
<tr>
    <td>$ServiceDisplayName</td>
    <td>$ServiceName</td>
    <td>
        <div class="table-status $StatusClass">
            <span class="legend-dot $DotClass"></span>
            <span>$ServiceStatusText</span>
        </div>
    </td>
    <td>$ServiceStartMode</td>
    <td>$ServiceProcessID</td>
</tr>
"@

        }
    }
    $Rows
}

