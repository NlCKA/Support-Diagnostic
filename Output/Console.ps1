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
    
    Write-Host("`t[ANALYSE MEMOIRE]")
    Write-Host "`t`t" -NoNewline
    Write-SDAnalysisResult -Result $Diagnostic.Analysis.Memory

    Write-Host("`t[STOCKAGE]")
    foreach ($Result in $Diagnostic.Analysis.Storage) {
        Write-Host "`t`t" -NoNewline
        Write-SDAnalysisResult -Result $Result
    }

    Write-Host("`n[RESEAU]")
    
    Write-Host "`t[ANALYSE RESEAU]"
    foreach ($Result in $Diagnostic.Analysis.Network) {
        Write-Host "`t`t" -NoNewline
        Write-SDAnalysisResult -Result $Result
    }

    # $Adapters = $Diagnostic.Network.Adapters | Sort-Object -Property InterfaceIndex
    # foreach($Adapter in $Adapters) {
    #     # if ($null -ne $Adapter.InterfaceIPPrefixLength -and
    #     #     $null -ne $Adapter.InterfaceIPV4Address) {
    #     #     $IPv4 = "$($Adapter.InterfaceIPV4Address)/$($Adapter.InterfaceIPPrefixLength)"
    #     # } else {
    #     #     $IPv4 = "Indisponible"
    #     # }
    #     if ($null -ne $Adapter.InterfaceDefaultGateway) {
    #         $Gateway = $Adapter.InterfaceDefaultGateway
    #     } else {
    #         $Gateway = "Aucune"
    #     }
    #     if (@($Adapter.InterfaceDNSServers).Count -ne 0) {
    #         $DNS = $Adapter.InterfaceDNSServers -join ", "
    #     } else {
    #         $DNS = "Aucun serveur configuré"
    #     }


    #     Write-Host("$($Adapter.InterfaceName) ($($Adapter.InterfaceStatus))")
    #     Write-SDConsoleLine -Label "    IPv4"  -Value $IPv4
    #     Write-SDConsoleLine -Label "    Passerelle" -Value "$($Gateway)"
    #     Write-SDConsoleLine -Label "    DNS" -Value "$($DNS)"
    #     Write-SDConsoleLine -Label "    DHCP" -Value "$($Adapter.InterfaceDHCPStatus)"
    # }
}