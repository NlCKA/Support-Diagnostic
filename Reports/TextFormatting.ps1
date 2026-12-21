function Format-SDTextReport {
    param (
        [PSCustomObject]$Diagnostic
    )
    $Name = $Diagnostic.System.ComputerName

    $AttentionPoint = $Diagnostic | Where-Object { $_.Members -in @('Warning', 'Error', 'Unknown') }

    $AttentionPoint

    $Text = @"
SUPPORT DIAGNOSTIC

RAPPORT DE DIAGNOSTIC
========================================
Poste                   : $Name
Date                    : $(Format-SDDateTime -Value $Diagnostic.StartedAt -IncludeSeconds)
Système                 : $($Diagnostic.System.WindowsName)
Durée du diagnostic     : $(Format-SDDuration -Value $Diagnostic.Duration)

Synthèse
========================================
Total des contrôles     : $($Diagnostic.Summary.Total)
Résultats conformes     : $($Diagnostic.Summary.OK)
Avertissements          : $($Diagnostic.Summary.Warning)
Erreurs critiques       : $($Diagnostic.Summary.Error)
Résultats indéterminés  : $($Diagnostic.Summary.Unknown)
Contrôles ignorés       : $($Diagnostic.Summary.Skipped)
Informations            : $($Diagnostic.Summary.Info)

$(Format-SDTextAttentionSection -Analysis $Diagnostic.Analysis)
"@

$Text
}

function Format-SDTextAttentionSection {
    param (
        [PSCustomObject]$Analysis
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
POINTS D'ATTENTION
========================================
"@
    
    if ($Results.Count -eq 0) {
        $Text += "`nAucun point d'attention détecté."
    } else {

        foreach ($Result in $Results) {
            $Text += @"
    
    
[$(Format-SDStatusLabel -Value $Result.Status)] $($Result.Target)
$($Result.Message) ($(Format-SDAnalysisValue $Result))`n`n
"@
        }
    }

    $Text += Format-SDTextTechnicalSection -Diagnostic $Diagnostic

    $Text
}

function Format-SDTextTechnicalSection {
    param (
        [PSCustomObject]$Diagnostic
    )
    $System = $Diagnostic.System
    $Hardware = $Diagnostic.Hardware
    $Volumes = $Diagnostic.Hardware.Volumes
    $Networks = $Diagnostic.Network.Adapters

    $VolumeText = "[Stockage]`n"
    if (@($Volumes).Count -gt 0) {
        foreach ($Volume in $Volumes) {
            $VolumeText += "$($Volume.VolumeLetter)                 : $(Format-SDSize -Value $Volume.VolumeRemainingSize) disponibles / $(Format-SDSize -Value $Volume.VolumeTotalSize) ($(Format-SDPercentage -Value $Volume.VolumeFreeSpacePercent))`n"
        }
    } else {
        $VolumeText += "Aucun volume de stockage disponible.`n"
    }

    $NetworkText = "[Réseau]`n"
    if (@($Networks).Count -gt 0) {
        $NetworkUp = $Networks | Where-Object { $_.InterfaceStatus -eq 'Up'}
        foreach ($Network in $NetworkUp) {
            $NetworkText += @"
Interface active                : $($Network.InterfaceName)
Adresse IPv4                    : $($Network.InterfaceIPV4Address)
Passerelle                      : $($Network.InterfaceDefaultGateway)`n`n
"@
        }
    } else { $NetworkText += "Aucune interface réseau active détectée.`n`n" }
    $InternetMess =     if ($Diagnostic.Connectivity.Internet.Reachable -eq $true) { 'Destination externe accessible' } 
                        elseif ($Diagnostic.Connectivity.Internet.Reachable -eq $false) { 'Aucune réponse ICMP' }
                        else { 'Test indisponible' }
    $DnsMess =          if ($Diagnostic.Connectivity.DNS.ResolutionSucceeded -eq $true) { 'Résolution réussie' } 
                        elseif ($Diagnostic.Connectivity.DNS.ResolutionSucceeded -eq $false) { 'Échec de résolution' }
                        else { 'Test indisponible' } 
    
    $NetworkText += @"
Connectivité Internet           : $($InternetMess)
Résolution DNS                  : $($DnsMess)
"@
    $Text = @"
INFORMATIONS TECHNIQUES
========================================
[Système]
Modèle                  : $($System.Model)
Architecture            : $($System.Architecture)
Build Windows           : $($System.WindowsBuild)
Temps de fonctionnement : $(Format-SDDuration -Value $System.UpTime)

[Matériel]
Processeur              : $($Hardware.ProcessorName)
Mémoire totale          : $(Format-SDSize -Value $Hardware.TotalMemory)
Mémoire utilisée        : $(Format-SDSize -Value $Hardware.UsedMemory) ($(Format-SDPercentage -Value $Hardware.UsedMemoryPercentage))

$VolumeText

$NetworkText
"@

    $Text
}

