function Format-SDTextReport {
    param (
        [PSCustomObject]$Diagnostic,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $SummaryLines = foreach ($Summary in $Diagnostic.Summary.PSObject.Properties) {
        $Translation = Get-SDLocalizedString -Key "TextReport.Summary.$($Summary.Name)" -Localization $Localization
        Format-SDTextLine -Label $Translation -Value $Summary.Value
    }
    $SummaryText = $SummaryLines -join "`n"
    $Text = @"
SUPPORT DIAGNOSTIC

$(Get-SDLocalizedString -Key "TextReport.Sections.Report" -Localization $Localization)
========================================
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.ComputerName" -Localization $Localization) -Value $Diagnostic.System.ComputerName)
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.Date" -Localization $Localization) -Value (Format-SDDateTime -Value $Diagnostic.StartedAt -IncludeSeconds -Localization $Localization))
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.OperatingSystem" -Localization $Localization) -Value $Diagnostic.System.WindowsName)
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.Duration" -Localization $Localization) -Value (Format-SDDuration -Value $Diagnostic.Duration -Localization $Localization))

$(Get-SDLocalizedString -Key "TextReport.Sections.Summary" -Localization $Localization)
========================================
$SummaryText

$(Format-SDTextAttentionSection -Analysis $Diagnostic.Analysis -Localization $Localization)

$(Format-SDTextTechnicalSection -Diagnostic $Diagnostic -Localization $Localization)
"@

    $Text
}

function Format-SDTextAttentionSection {
    param (
        [PSCustomObject]$Analysis,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )

    $AllResult = @(
        @(
            $Analysis.Memory
            $Analysis.Storage
            $Analysis.Network
            $Analysis.Services
            $Analysis.Event
            $Analysis.Connectivity
        ) | Where-Object { $null -ne $_ }
    )

    $StatusList = @(
        'Warning'
        'Error'
        'Unknown'
    )
    $Results = @(
        $AllResult | Where-Object { $_.Status -in $StatusList }
    )
    $Text = @"
$(Get-SDLocalizedString -Key "TextReport.Sections.Attention" -Localization $Localization)
========================================
"@
    if ($Results.Count -eq 0) {
        $AttentionPoint = Get-SDLocalizedString -Key "TextReport.Messages.NoAttentionPoints" -Localization $Localization
        $Text += "`n$AttentionPoint"
    } else {

        foreach ($Result in $Results) {
            $StatusLabel = Format-SDStatusLabel -Value $Result.Status -Localization $Localization
            $Target = Get-SDAnalysisTarget -Result $Result -Localization $Localization
            $Message = Get-SDAnalysisMessage -Result $Result -Localization $Localization
            $FormattedValue = Format-SDAnalysisValue -Result $Result -Localization $Localization
            if ($FormattedValue -ne "—") {
                $Text += "`n`n[$StatusLabel] $Target`n$Message ($FormattedValue)"
            } else {
                $Text += "`n`n[$StatusLabel] $Target`n$Message"
            }
        }
    }
    $Text
}

function Format-SDTextTechnicalSection {
    param (
        [PSCustomObject]$Diagnostic,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $System = $Diagnostic.System
    $Hardware = $Diagnostic.Hardware
    $Volumes = $Diagnostic.Hardware.Volumes
    $Networks = $Diagnostic.Network.Adapters

    $VolumeText = "[$(Get-SDLocalizedString -Key 'TextReport.Sections.Storage' -Localization $Localization)]`n"

    if (@($Volumes).Count -gt 0) {
        foreach ($Volume in $Volumes) {
            $Arguments = @(
                (Format-SDSize -Value $Volume.VolumeRemainingSize -Localization $Localization)
                (Format-SDSize -Value $Volume.VolumeTotalSize -Localization $Localization)
                (Format-SDPercentage -Value $Volume.VolumeFreeSpacePercent -Localization $Localization)
            )

            $Message = Get-SDLocalizedString -Key "TextReport.Messages.StorageAvailability" -Arguments $Arguments -Localization $Localization

            $VolumeText += (Format-SDTextLine -Label $Volume.VolumeLetter -Value $Message) + "`n"
        }
    } else {
        $VolumeText += (Get-SDLocalizedString -Key "TextReport.Messages.NoStorageVolumes" -Localization $Localization) + "`n"
    }

    $NetworkText = "[$(Get-SDLocalizedString -Key 'TextReport.Sections.Network' -Localization $Localization)]`n"

    $NetworkUp = @(
        $Networks | Where-Object { $_.InterfaceStatus -eq 'Up' }
    )

    if ($NetworkUp.Count -gt 0) {
        foreach ($Network in $NetworkUp) {
            $NetworkText += @"
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key 'TextReport.Labels.ActiveInterface' -Localization $Localization) -Value $Network.InterfaceName -Width 32)
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key 'TextReport.Labels.IPv4Address' -Localization $Localization) -Value $Network.InterfaceIPV4Address -Width 32)
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key 'TextReport.Labels.Gateway' -Localization $Localization) -Value $Network.InterfaceDefaultGateway -Width 32)`n`n
"@
        }
    } else { 
            $NetworkText += (Get-SDLocalizedString -Key 'TextReport.Messages.NoActiveInterfaces' -Localization $Localization) + "`n`n"
    }
    $InternetMess =     if ($Diagnostic.Connectivity.Internet.Reachable -eq $true) { Get-SDLocalizedString -Key 'TextReport.Messages.InternetReachable' -Localization $Localization } 
                        elseif ($Diagnostic.Connectivity.Internet.Reachable -eq $false) { Get-SDLocalizedString -Key 'TextReport.Messages.InternetUnreachable' -Localization $Localization }
                        else { Get-SDLocalizedString -Key 'TextReport.Messages.TestUnavailable' -Localization $Localization }
    $DnsMess =          if ($Diagnostic.Connectivity.DNS.ResolutionSucceeded -eq $true) { Get-SDLocalizedString -Key 'TextReport.Messages.DNSResolved' -Localization $Localization } 
                        elseif ($Diagnostic.Connectivity.DNS.ResolutionSucceeded -eq $false) { Get-SDLocalizedString -Key 'TextReport.Messages.DNSFailed' -Localization $Localization }
                        else { Get-SDLocalizedString -Key 'TextReport.Messages.TestUnavailable' -Localization $Localization } 
    
    $NetworkText += @"
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key 'TextReport.Labels.InternetConnectivity' -Localization $Localization) -Value $InternetMess -Width 32)
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key 'TextReport.Labels.DNSResolution' -Localization $Localization) -Value $DnsMess -Width 32)
"@
    $Text = @"
$(Get-SDLocalizedString -Key "TextReport.Sections.Technical" -Localization $Localization)
========================================
[$(Get-SDLocalizedString -Key "TextReport.Sections.System" -Localization $Localization)]
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.Model" -Localization $Localization) -Value $System.Model)
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.Architecture" -Localization $Localization) -Value $System.Architecture)
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.WindowsBuild" -Localization $Localization) -Value $System.WindowsBuild)
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.UpTime" -Localization $Localization) -Value (Format-SDDuration -Value $System.UpTime -Localization $Localization))

[$(Get-SDLocalizedString -Key "TextReport.Sections.Hardware" -Localization $Localization)]
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.Processor" -Localization $Localization) -Value $Hardware.ProcessorName)
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.TotalMemory" -Localization $Localization) -Value (Format-SDSize -Value $Hardware.TotalMemory -Localization $Localization))
$(Format-SDTextLine -Label (Get-SDLocalizedString -Key "TextReport.Labels.UsedMemory" -Localization $Localization) -Value "$(Format-SDSize -Value $Hardware.UsedMemory -Localization $Localization) ($(Format-SDPercentage -Value $Hardware.UsedMemoryPercentage -Localization $Localization))")

$VolumeText

$NetworkText
"@

    $Text
}

function Format-SDTextLine {
    param (
        [string]$Label,
        $Value,
        [int]$Width = 24
    )

    # Gestion des valeurs absentes
    if ([string]::IsNullOrWhiteSpace([string]$Value)) {
        $Value = "—"
    }

    $Characters = "{0, -$Width} : {1}" -f $Label, $Value 

    return $Characters
}
