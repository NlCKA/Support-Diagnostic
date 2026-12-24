function Format-SDHtmlServicesRows {
    param (
        [PSCustomObject]$Diagnostic,
        [pscustomObject]$Localization = (Get-SDLocalization)
    )

    $Services = @(
        $Diagnostic.Services.Services |
            Where-Object { $null -ne $_ }
    )

    if (@($Services).Count -eq 0) {
        $EmptyMessage = Get-SDLocalizedString -Key 'HtmlReport.Messages.NoServices' -Localization $Localization
        $EmptyMessage = [System.Net.WebUtility]::HtmlEncode($EmptyMessage)
        $Rows = @"
<tr>
    <td colspan="5" class="empty-state">
        $EmptyMessage
    </td>
</tr>
"@
    } else {
        $Rows = foreach ($Service in $Services) {
            $ServiceDisplayName = $Service.ServiceDisplayName
            $ServiceName = $Service.ServiceName

            $ServiceStartMode = switch ($Service.ServiceStartMode) {
                "Auto" { Get-SDLocalizedString -Key 'HtmlReport.Services.StartModes.Auto' -Localization $Localization }
                "Manual" { Get-SDLocalizedString -Key 'HtmlReport.Services.StartModes.Manual' -Localization $Localization }
                "Disabled" { Get-SDLocalizedString -Key 'HtmlReport.Services.StartModes.Disabled' -Localization $Localization }
                Default    { Get-SDLocalizedString -Key 'Common.Unknown' -Localization $Localization }
            }
            if ($null -eq $Service.ServiceProcessId -or $Service.ServiceProcessId -eq 0) {
                $ServiceProcessID = "—"
            } else {
                $ServiceProcessID = $Service.ServiceProcessId
            }
            
            $ServiceStatus = $Service.ServiceState

            switch ($ServiceStatus) {
                "Running" {
                    $DotClass = "success"
                    $ServiceStatusText = Get-SDLocalizedString -Key 'HtmlReport.Services.States.Running' -Localization $Localization
                }
                "Stopped" {
                    $DotClass = "unknown"
                    $ServiceStatusText = Get-SDLocalizedString -Key 'HtmlReport.Services.States.Stopped' -Localization $Localization
                }
                "Paused" {
                    $DotClass = "info"
                    $ServiceStatusText = Get-SDLocalizedString -Key 'HtmlReport.Services.States.Paused' -Localization $Localization
                }
                Default {
                    $DotClass = "unknown"
                    $ServiceStatusText = Get-SDLocalizedString -Key 'Common.Unknown' -Localization $Localization
                }

            }
            $StatusClass = "status-$DotClass"

            $ServiceDisplayName = [System.Net.WebUtility]::HtmlEncode($ServiceDisplayName)
            $ServiceName = [System.Net.WebUtility]::HtmlEncode($ServiceName)
            $ServiceStatusText = [System.Net.WebUtility]::HtmlEncode($ServiceStatusText)
            $ServiceStartMode = [System.Net.WebUtility]::HtmlEncode($ServiceStartMode)
            $ServiceProcessID = [System.Net.WebUtility]::HtmlEncode($ServiceProcessID)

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
    $Rows -join "`n"
}

