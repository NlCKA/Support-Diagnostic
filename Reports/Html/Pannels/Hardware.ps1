function Get-SDHtmlHardwareDetails {
    param (
        [PSCustomObject]$Diagnostic,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )

    $Hardware = $Diagnostic.Hardware

    $Replacements = @{
        '{{CPU_CORES}}' = $Hardware.CoresCount
        '{{CPU_THREADS}}' = $Hardware.ThreadCount
        '{{MEMORY_TOTAL}}' = Format-SDSize -Value $Hardware.TotalMemory -Localization $Localization
        '{{MEMORY_USED}}' = Format-SDSize -Value $Hardware.UsedMemory -Localization $Localization
        '{{MEMORY_AVAILABLE}}' = Format-SDSize -Value $Hardware.AvailableMemory -Localization $Localization

    }
    $Replacements
}

function Format-SDHtmlStorageRows {
    param (
        [PSCustomObject]$Diagnostic,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )
    $Rows = ""
    $Volumes = @($Diagnostic.Hardware.Volumes | Where-Object { $null -ne $_ })

    if (@($Volumes).Count -eq 0) {
        $EmptyMessage = Get-SDLocalizedString -Key 'HtmlReport.Messages.NoStorageVolumes' -Localization $Localization
        $EmptyMessage = [System.Net.WebUtility]::HtmlEncode($EmptyMessage)
        $Rows = @"
<tr>
    <td colspan="5" class="empty-state">
        $EmptyMessage
    </td>
</tr>
"@
    } else {
        $Rows = foreach ($Volume in $Volumes) {
            $StorageResult = $Diagnostic.Analysis.Storage |
                Where-Object { $_.Target -eq "$($Volume.VolumeLetter):" } |
                Select-Object -First 1

            $StatusClass = Get-SDHtmlStatusClass -Status $StorageResult.Status
            $UsedPercent = if ($null -ne $Volume.VolumeFreeSpacePercent) {
                [Math]::Round((100 - $Volume.VolumeFreeSpacePercent), 2)
            } else {
                $null
            }

            $FormattedPercentage = Format-SDPercentage -Value $UsedPercent -Localization $Localization

            $CssPercent = if ($null -ne $UsedPercent) {
                $UsedPercent.ToString([cultureinfo]::InvariantCulture)
            } else {
                '0'
            }
            
            $VolumeLetter = [System.Net.WebUtility]::HtmlEncode([string]$Volume.VolumeLetter)
            $TotalSize = [System.Net.WebUtility]::HtmlEncode((Format-SDSize -Value $Volume.VolumeTotalSize -Localization $Localization))
            $UsedSize = [System.Net.WebUtility]::HtmlEncode((Format-SDSize -Value $Volume.VolumeUsedSpace -Localization $Localization))
            $RemainingSize = [System.Net.WebUtility]::HtmlEncode((Format-SDSize -Value $Volume.VolumeRemainingSize -Localization $Localization))
            $FormattedPercentage = [System.Net.WebUtility]::HtmlEncode($FormattedPercentage)
            
            @"
<tr>
    <td>${VolumeLetter}:</td>
    <td>$TotalSize</td>
    <td>$UsedSize</td>
    <td>$RemainingSize</td>
    <td>
    <div class="table-usage">
        <span class="table-usage-value">$FormattedPercentage</span>
        <div class="usage-bar">
            <div class="usage-fill $StatusClass"
                 style="width: $CssPercent%;">
            </div>
        </div>
    </div>
</td>
</tr>
"@
        }
    }


    [PSCustomObject]@{
        Rows = $Rows -join "`n"
    }
}
