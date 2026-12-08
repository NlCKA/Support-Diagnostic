function Show-SDDiagnostic {
    param (
        $Diagnostic,
        [ValidateSet("Summary", "Detailed")]
        [string]$ViewMode = "Detailed"
    )
    $Analysis = $Diagnostic.Analysis

    $UpTime = Format-SDDuration -Value $Diagnostic.System.UpTime

    Write-Host("SUPPORT DIAGNOSTIC — V1")
    Write-Host("─────────────────────────────────")

    Write-Host("`n[SYNTHESE]")
    $Summary = Get-SDDiagnosticSummary -Analysis $Analysis
    Write-SDDiagnosticSummary -Summary $Summary

    Write-Host("`n[SYSTEME]")
    Write-SDConsoleLine -Label "Poste" -Value $Diagnostic.System.ComputerName
    Write-SDConsoleLine -Label "Windows" -Value $Diagnostic.System.WindowsName
    Write-SDConsoleLine -Label "Constructeur" -Value $Diagnostic.System.Manufacturer
    Write-SDConsoleLine -Label "UpTime" -Value $UpTime


    Write-Host("`n[MATERIEL]")
    
    Write-SDAnalysisSection `
        -Title "ANALYSE MEMOIRE" `
        -Results @($Analysis.Memory) `
        -ViewMode $ViewMode
    
    Write-SDAnalysisSection `
        -Title "STOCKAGE" `
        -Results @($Analysis.Storage) `
        -ViewMode $ViewMode

    Write-Host("`n[SERVICES WINDOWS]")

    Write-SDAnalysisSection `
        -Title "ANALYSE SERVICES" `
        -Results @($Analysis.Services) `
        -ViewMode $ViewMode

    Write-Host("`n[RESEAU]")
    
    Write-SDAnalysisSection `
        -Title "ANALYSE RESEAU" `
        -Results @($Analysis.Network) `
        -ViewMode $ViewMode
    
    Write-SDAnalysisSection `
        -Title "CONNECTIVITÉ RÉSEAU" `
        -Result @($Analysis.Connectivity) `
        -ViewMode $ViewMode

    Write-Host("`n[JOURNAUX D'EVENEMENTS]")
    Write-SDAnalysisSection `
        -Title "ANALYSE EVENEMENTS" `
        -Results @($Analysis.Event)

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