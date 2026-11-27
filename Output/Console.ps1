function Write-SDConsoleLine {
    param (
        [string]$Label,
        $Value
    )
    if ($null -eq $Value) {
        $Value = "Indisponible"
    }

    Write-Host("{0,-20} : {1}" -f $Label, $Value)
}
function Show-SDDiagnostic {
    param (
        $Diagnostic
    )
    $UpTime = Format-SDDuration -Value $Diagnostic.System.UpTime

    Write-Host("SUPPORT DIAGNOSTIC — V1")
    Write-Host("─────────────────────────────────")

    Write-Host("[SYSTEME]")
    Write-SDConsoleLine -Label "Poste" -Value $Diagnostic.System.ComputerName
    Write-SDConsoleLine -Label "Windows" -Value $Diagnostic.System.WindowsName
    Write-SDConsoleLine -Label "Constructeur" -Value $Diagnostic.System.Manufacturer
    Write-SDConsoleLine -Label "UpTime" -Value $UpTime


    Write-Host("`n[MATERIEL]")
    $TotalMemory = Format-SDSize -Value $Diagnostic.Hardware.TotalMemory
    $UsedMemory = Format-SDSize -Value $Diagnostic.Hardware.UsedMemory
    $MemoryPercentage = Format-SDPercentage -Value $Diagnostic.Hardware.UsedMemoryPercentage
    
    # $Volumes = $Diagnostic.Hardware.Volumes | Sort-Object -Property VolumeLetter
    
    Write-SDConsoleLine -Label "Processeur" -Value $Diagnostic.Hardware.ProcessorName
    Write-SDConsoleLine -Label "Mémoire total"  -Value $TotalMemory
    Write-SDConsoleLine -Label "Mémoire utilisée" -Value "$UsedMemory ($MemoryPercentage)"

    Write-Host("`n[STOCKAGE]")
    foreach ($Result in $Diagnostic.Analysis.Storage) {
        $Value = Format-SDPercentage -Value $Result.Value

        Write-Host("[$($Result.Status)] $($Result.Volume): - $Value disponibles")
    }

    # foreach($Volume in $Volumes) {
    #     $FreeSpace = Format-SDSize -Value $Volume.VolumeRemainingSize
    #     $FreeSpacePercent = Format-SDPercentage -Value $Volume.VolumeFreeSpacePercent
    #     Write-SDConsoleLine -Label "Stockage" -Value "$($Volume.VolumeLetter): $FreeSpace disponibles ($FreeSpacePercent)"
    # }

    Write-Host("`n[RESEAU]")
    $Adapters = $Diagnostic.Network.Adapters | Sort-Object -Property InterfaceIndex
    foreach($Adapter in $Adapters) {
        if ($null -ne $Adapter.InterfaceIPPrefixLength -and
            $null -ne $Adapter.InterfaceIPV4Address) {
            $IPv4 = "$($Adapter.InterfaceIPV4Address)/$($Adapter.InterfaceIPPrefixLength)"
        } else {
            $IPv4 = "Indisponible"
        }
        if ($null -ne $Adapter.InterfaceDefaultGateway) {
            $Gateway = $Adapter.InterfaceDefaultGateway
        } else {
            $Gateway = "Aucune"
        }
        if (@($Adapter.InterfaceDNSServers).Count -ne 0) {
            $DNS = $Adapter.InterfaceDNSServers -join ", "
        } else {
            $DNS = "Aucun serveur configuré"
        }


        Write-Host("$($Adapter.InterfaceName) ($($Adapter.InterfaceStatus))")
        Write-SDConsoleLine -Label "    IPv4"  -Value $IPv4
        Write-SDConsoleLine -Label "    Passerelle" -Value "$($Gateway)"
        Write-SDConsoleLine -Label "    DNS" -Value "$($DNS)"
        Write-SDConsoleLine -Label "    DHCP" -Value "$($Adapter.InterfaceDHCPStatus)"
    }
}