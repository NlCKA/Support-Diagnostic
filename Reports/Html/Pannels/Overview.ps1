function Get-SDHtmlGlobalStatus {
    param (
        $Summary,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )

    if ($Summary.Error -gt 0) {
        $Message = Get-SDLocalizedString -Key 'HtmlReport.Status.Global.Error' -Localization $Localization
        $CssClass = "status-error"
    } elseif ($Summary.Warning -gt 0) {
        $Message = Get-SDLocalizedString -Key 'HtmlReport.Status.Global.Warning' -Localization $Localization
        $CssClass = "status-warning"
    } elseif ($Summary.Unknown -gt 0) {
        $Message = Get-SDLocalizedString -Key 'HtmlReport.Status.Global.Unknown' -Localization $Localization
        $CssClass = "status-unknown"
    } elseif ($Summary.OK -gt 0) {
        $Message = Get-SDLocalizedString -Key 'HtmlReport.Status.Global.OK' -Localization $Localization
        $CssClass = "status-success"
    } else {
        $Message = Get-SDLocalizedString -Key 'HtmlReport.Status.Global.Unknown' -Localization $Localization
        $CssClass = "status-unknown"
    }
    [PSCustomObject]@{
        Message = $Message
        CssClass = $CssClass 
    }
}

function Format-SDHtmlAttentionSection {
    param (
        [PSCustomObject]$Diagnostic,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )

    $AttentionResults = @(
        $Diagnostic.Analysis.PSObject.Properties | 
        ForEach-Object { $_.Value } |
        Where-Object { $_.Status -in @("Warning", "Error", "Unknown")})
    if ($AttentionResults.Count -eq 0) {
        $EmptyMessage = Get-SDLocalizedString -Key 'HtmlReport.Messages.NoAttentionPoints' -Localization $Localization
        $EmptyMessage = [System.Net.WebUtility]::HtmlEncode($EmptyMessage)
        $Rows = @"
<tr>
    <td colspan="4" class="empty-state">
        $EmptyMessage
    </td>
</tr>
"@
    } else {
        $Rows = Format-SDHtmlAnalysisRows -Results $AttentionResults -Localization $Localization
    }


    [PSCustomObject]@{
        Rows = $Rows -join "`n"
        Count = $AttentionResults.Count
    }
}

function Get-SDHtmlHardwareOverview {
    param (
        [PSCustomObject]$Diagnostic,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )
    $Hardware = $Diagnostic.Hardware
    $System = $Diagnostic.System
    $Volume = $Hardware.Volumes | Where-Object { $_.VolumeLetter -eq 'C'}
    $StorageResult = $Diagnostic.Analysis.Storage |
        Where-Object { $_.Target -eq 'C:' }

    $MemoryStatusClass = Get-SDHtmlStatusClass -Status $Diagnostic.Analysis.Memory.Status
    $StorageStatusClass = Get-SDHtmlStatusClass -Status $StorageResult.Status

    if ($null -ne $Volume -and $null -ne $Volume.VolumeFreeSpacePercent) {
        $StorageUsedPercent = 100 - $Volume.VolumeFreeSpacePercent
    } else {
        $StorageUsedPercent = $null
    }
    $Core = Format-SDCount -Value $Hardware.CoresCount -UnitKey 'Units.Core' -Localization $Localization
    $Threads = Format-SDCount -Value $Hardware.ThreadCount -UnitKey 'Units.Thread' -Localization $Localization

    $MemoryCssPercent = if ($null -ne $Hardware.UsedMemoryPercentage) {
        $Hardware.UsedMemoryPercentage.ToString([cultureinfo]::InvariantCulture)
    } else {
        '0'
    }

    $StorageCssPercent = if ($null -ne $StorageUsedPercent) {
        $StorageUsedPercent.ToString([cultureinfo]::InvariantCulture)
    } else {
        '0'
    }

    $Replacements = @{
        '{{CPU_NAME}}' = $Hardware.ProcessorName
        '{{CPU_CORES_THREADS}}' = "$Core / $Threads"
        '{{MEMORY_USAGE}}' = "$(Format-SDSize -Value $Hardware.UsedMemory -Localization $Localization) / $(Format-SDSize -Value $Hardware.TotalMemory -Localization $Localization) ($(Format-SDPercentage -Value $Hardware.UsedMemoryPercentage -Localization $Localization))"
        '{{STORAGE_USAGE}}' = "$(Format-SDSize -Value $Volume.VolumeUsedSpace -Localization $Localization) / $(Format-SDSize -Value $Volume.VolumeTotalSize -Localization $Localization) ($(Format-SDPercentage -Value $StorageUsedPercent -Localization $Localization))"
        '{{STORAGE_PERCENT}}' = $StorageCssPercent
        '{{MEMORY_PERCENT}}' = $MemoryCssPercent
        '{{MEMORY_PERCENT_TEXT}}' = Format-SDPercentage -Value $Hardware.UsedMemoryPercentage -Localization $Localization
        '{{UPTIME}}' = (Format-SDDuration -Value $System.UpTime -Localization $Localization)
        '{{MEMORY_STATUS_CLASS}}' = $MemoryStatusClass
        '{{STORAGE_STATUS_CLASS}}' = $StorageStatusClass
    }

    $Replacements
}

function Get-SDHtmlConnectivityOverview {
    param (
        [PSCustomObject]$Diagnostic,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )

    $Network = $Diagnostic.Network.Adapters
    $Connectivity = $Diagnostic.Connectivity
    $Internet = $Connectivity.Internet
    $DNS = $Connectivity.DNS.ResolutionSucceeded

    $ActiveInterface = $Network |
        Where-Object {
            $_.InterfaceStatus -eq 'Up' -and
            $_.HasDefaultRoute -eq $true
        } |
        Select-Object -First 1
        
    if ($null -ne $ActiveInterface) {
        $InterfaceName = $ActiveInterface.InterfaceName

        $Gateway = $Connectivity.Gateway |
            Where-Object { $_.InterfaceName -eq $ActiveInterface.InterfaceName } |
            Select-Object -First 1
    } else {
        $InterfaceName = Get-SDLocalizedString -Key 'HtmlReport.Messages.NoActiveInterface' -Localization $Localization
        $Gateway = $null
    }

    if ($DNS) {
        $DnsMessage = Get-SDLocalizedString -Key 'HtmlReport.Status.DNS.Succeeded' -Localization $Localization
        $DnsClass = "status-success"
    } elseif ($DNS -eq $false) {
        $DnsMessage = Get-SDLocalizedString -Key 'HtmlReport.Status.DNS.Failed' -Localization $Localization
        $DnsClass = "status-error"
    } else {
        $DnsMessage = Get-SDLocalizedString -Key 'Common.Unknown' -Localization $Localization
        $DnsClass = "status-unknown"
    }

    if ($Internet.CollectionSucceeded -and $null -ne $Internet.AverageResponseTime) {
        $InternetLatency = Format-SDLatency -Value $Internet.AverageResponseTime -Localization $Localization
    } else {
        $InternetLatency = '—'
    }

    if ($Internet.CollectionSucceeded -and $null -ne $Internet.PacketLossPercentage) {
        $PacketLoss = Format-SDPercentage -Value $Internet.PacketLossPercentage -Localization $Localization
    } else {
        $PacketLoss = '—'
    }


    $GatewayStatus = Get-SDConnectivityStatus -Connectivity $Gateway -Localization $Localization
    $InternetStatus = Get-SDConnectivityStatus -Connectivity $Internet -Localization $Localization

    $Replacements = @{
        '{{ACTIVE_INTERFACE}}' = $InterfaceName
        '{{GATEWAY_STATUS}}' = $GatewayStatus.Message
        '{{GATEWAY_STATUS_CLASS}}' = $GatewayStatus.Class
        '{{INTERNET_STATUS}}' = $InternetStatus.Message
        '{{INTERNET_STATUS_CLASS}}' = $InternetStatus.Class
        '{{INTERNET_LATENCY}}' = $InternetLatency
        '{{PACKET_LOSS}}' = $PacketLoss
        '{{DNS_STATUS}}' = $DnsMessage
        '{{DNS_STATUS_CLASS}}' = $DnsClass
    }

    $Replacements
}
