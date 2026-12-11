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

    $Replacements += (Get-SDHtmlHardwareOverview -Diagnostic $Diagnostic)
    $Replacements += (Get-SDHtmlConnectivityOverview -Diagnostic $Diagnostic)

    foreach ($Key in $Replacements.Keys) {
        $Value = [System.Net.WebUtility]::HtmlEncode([string]$Replacements[$Key])
        $Templates = $Templates.Replace($Key, $Value)
    }

    $Templates = $Templates.Replace(
        '{{ATTENTION_ROWS}}',
        $AttentionSection.Rows
    
    )
    $Templates = Add-SDHtmlAssets -Html $Templates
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

function Get-SDHtmlHardwareOverview {
    param (
        [PSCustomObject]$Diagnostic
    )
    $Hardware = $Diagnostic.Hardware
    $System = $Diagnostic.System
    $Volume = $Hardware.Volumes | Where-Object { $_.VolumeLetter -eq 'C'}
    $StorageResult = $Diagnostic.Analysis.Storage |
        Where-Object { $_.Target -eq 'C:' }

    # Write-Host $Diagnostic.Analysis.Storage 
    $MemoryStatusClass = Get-SDHtmlStatusClass -Status $Diagnostic.Analysis.Memory.Status
    $StorageStatusClass = Get-SDHtmlStatusClass -Status $StorageResult.Status

    $StorageUsedPercent = 100 - $Volume.VolumeFreeSpacePercent

    $Replacements = @{
        '{{CPU_NAME}}' = $Hardware.ProcessorName
        '{{CPU_CORES_THREADS}}' = "$($Hardware.CoresCount) coeurs / $($Hardware.ThreadCount) threads"
        '{{MEMORY_USAGE}}' = "$($Hardware.UsedMemory) / $(Format-SDSize -Value $Hardware.TotalMemory) ($(Format-SDPercentage -Value $Hardware.UsedMemoryPercentage))"
        '{{MEMORY_PERCENT}}' = $Hardware.UsedMemoryPercentage
        '{{STORAGE_USAGE}}' = "$($Volume.VolumeUsedSpace) / $(Format-SDSize -Value $Volume.VolumeTotalSize) ($(Format-SDPercentage -Value $StorageUsedPercent))"
        '{{STORAGE_PERCENT}}' = $StorageUsedPercent
        '{{UPTIME}}' = (Format-SDDuration -Value $System.UpTime)
        '{{MEMORY_STATUS_CLASS}}' = $MemoryStatusClass
        '{{STORAGE_STATUS_CLASS}}' = $StorageStatusClass
    }

    $Replacements
}

function Get-SDHtmlStatusClass {
    param (
        [string]$Status
    )
    switch ($Status) {
        'OK' { $Class = 'success' }
        'Warning' { $Class = 'warning' }
        'Error' { $Class = 'error' }
        'Unknown' { $Class = 'unknown' }
        'Skipped' { $Class = 'skipped' }
        'Info' { $Class = 'info' }
        Default { $Class = 'unknown' }
    }

    $Class
}

function Get-SDHtmlConnectivityOverview {
    param (
        [PSCustomObject]$Diagnostic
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
        $InterfaceName = "Aucune interface active détectée"
        $Gateway = $null
    }

    if ($DNS) {
        $DnsMessage = "Fonctionnelle"
        $DnsClass = "status-success"
    } elseif ($DNS -eq $false) {
        $DnsMessage = "Échec de résolution"
        $DnsClass = "status-error"
    } else {
        $DnsMessage = "Indéterminé"
        $DnsClass = "status-unknown"
    }

    if ($Internet.CollectionSucceeded -and $null -ne $Internet.AverageResponseTime) {
        $InternetLatency = "$($Internet.AverageResponseTime) ms"
    } else {
        $InternetLatency = '—'
    }

    if ($Internet.CollectionSucceeded -and $null -ne $Internet.PacketLossPercentage) {
        $PacketLoss = Format-SDPercentage -Value $Internet.PacketLossPercentage
    } else {
        $PacketLoss = '—'
    }


    $GatewayStatus = Get-SDConnectivityStatus -Connectivity $Gateway
    $InternetStatus = Get-SDConnectivityStatus -Connectivity $Internet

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

function Get-SDConnectivityStatus {
    param (
        [parameter(Mandatory=$true)]
        [AllowNull()]
        [PSCustomObject]$Connectivity
    )

    if ($Connectivity.CollectionSucceeded) {
        if ($Connectivity.Reachable) {
            $ConnectivityStatusMsg = 'Accessible'
            $ConnectivityStatusClass = 'status-success'
        } else {
            $ConnectivityStatusMsg = 'Sans réponse ICMP'
            $ConnectivityStatusClass = 'status-warning'
        }
    } else {
        $ConnectivityStatusMsg = 'Indéterminé'
        $ConnectivityStatusClass = 'status-unknown'
    }

    $Return = [PSCustomObject]@{
        Message = $ConnectivityStatusMsg
        Class = $ConnectivityStatusClass
    }
    $Return
}

function Add-SDHtmlAssets {
    param (
        [string]$Html
    )
    $CssReplace = '<link rel="stylesheet" href="style.css">'
    $JSReplace = '<script src="main.js"></script>'

    $CssPath = Join-Path -Path $PSScriptRoot -ChildPath 'Templates\style.css'
    $JSPath = Join-Path -Path $PSScriptRoot -ChildPath 'Templates\main.js'

    $CssContent = Get-Content -Raw -Encoding UTF8 -LiteralPath $CssPath
    $JSContent = Get-COntent -Raw -Encoding UTF8 -LiteralPath $JSPath

    $Html = $Html.Replace(
        $CssReplace, 
        "<style>`n$CssContent`n</style>"
    )
    $Html = $Html.Replace(
        $JSReplace, 
        "<script>`n$JSContent`n</script>"
    )

    $Html
}
