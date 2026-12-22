function Get-SDHtmlHardwareDetails {
    param (
        [PSCustomObject]$Diagnostic
    )

    $Hardware = $Diagnostic.Hardware
    # $Diagnostic.Hardware.AvailableMemory

    $Replacements = @{
        '{{CPU_CORES}}' = $Hardware.CoresCount
        '{{CPU_THREADS}}' = $Hardware.ThreadCount
        '{{MEMORY_TOTAL}}' = Format-SDSize -Value $Hardware.TotalMemory
        '{{MEMORY_USED}}' = Format-SDSize -Value $Hardware.UsedMemory
        '{{MEMORY_AVAILABLE}}' = Format-SDSize -Value $Hardware.AvailableMemory

    }
    $Replacements
}

function Format-SDHtmlStorageRows {
    param (
        [PSCustomObject]$Diagnostic
    )
    $Rows = ""
    $Volumes = @($Diagnostic.Hardware.Volumes | Where-Object { $null -ne $_ })

    if (@($Volumes).Count -eq 0) {
        $Rows = @"
<tr>
    <td colspan="5" class="empty-state">
        Aucun volume de stockage disponible.
    </td>
</tr>
"@
    } else {
        $Rows = foreach ($Volume in $Volumes) {
            $StorageResult = $Diagnostic.Analysis.Storage |
                Where-Object { $_.Target -eq "$($Volume.VolumeLetter):" } |
                Select-Object -First 1

            $StatusClass = Get-SDHtmlStatusClass -Status $StorageResult.Status
            $UsedPercent =  [Math]::Round((100 - $Volume.VolumeFreeSpacePercent), 2)
            $FormattedPercentage = Format-SDPercentage -Value $UsedPercent
            $CssPercent = $UsedPercent.ToString([cultureinfo]::InvariantCulture)
            @"
<tr>
    <td>$($Volume.VolumeLetter):</td>
    <td>$(Format-SDSize -Value $Volume.VolumeTotalSize)</td>
    <td>$(Format-SDSize -Value $Volume.VolumeUsedSpace)</td>
    <td>$(Format-SDSize -Value $Volume.VolumeRemainingSize)</td>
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
