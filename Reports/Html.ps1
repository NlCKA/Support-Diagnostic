. .\Reports\HtmlFormatting.ps1 -Force
. .\Output\Formatting.ps1

$Diagnostic = [PSCustomObject]@{
    StartedAt = [datetime]'2026-12-11T10:30:00'
    FinishedAt = [datetime]'2026-12-11T10:30:46'
    Duration = [TimeSpan]::FromSeconds(46)

    System = [PSCustomObject]@{
        ComputerName = 'DEMO-PC-02'
        Manufacturer = 'Dell Inc.'
        Model = 'OptiPlex 7000'
        SerialNumber = 'DEMO-SN-001'
        BiosVersion = '1.12.0'
        WindowsName = 'Windows 11 Entreprise'
        WindowsVersion = '10.0.26100'
        WindowsBuild = '26100'
        Architecture = '64 bits'
        LastBootTime = [datetime]'2026-12-09T06:30:00'
        UpTime = [TimeSpan]::FromHours(52)
    }

    Summary = [PSCustomObject]@{
        Total   = 6
        OK      = 2
        Warning = 2
        Error   = 1
        Unknown = 1
        Skipped = 0
        Info    = 0
    }
    Analysis = [PSCustomObject]@{
        Storage = @(
            [PSCustomObject]@{
                ID      = 'STORAGE-001'
                Status  = 'Error'
                Target  = 'C:'
                Message = 'Espace disque insuffisant'
                Value   = 3
                Unit    = '%'
            }
        )
        Memory = @(
            [PSCustomObject]@{
                ID      = 'MEMORY-001'
                Status  = 'Warning'
                Target  = 'Mémoire'
                Message = 'Utilisation élevée de la mémoire'
                Value   = 85
                Unit    = '%'
            }
        )
        Network = @(
            [PSCustomObject]@{
                ID      = 'NETWORK-001'
                Status  = 'OK'
                Target  = 'Wi-Fi'
                Message = 'Configuration réseau valide'
                Value   = $null
                Unit    = $null
            }
        )
        Services = @(
            [PSCustomObject]@{
                ID      = 'SERVICE-001'
                Status  = 'Unknown'
                Target  = 'Service de démonstration'
                Message = "Impossible de déterminer l’état du service"
                Value   = $null
                Unit    = $null
            }
        )
        Event = @(
            [PSCustomObject]@{
                ID      = 'EVENT-001'
                Status  = 'Warning'
                Target  = 'Applications'
                Message = 'Des plantages applicatifs ont été détectés'
                Value   = 3
                Unit    = 'événements'
            }
        )
        Connectivity = @(
            [PSCustomObject]@{
                ID      = 'CONNECTIVITY-001'
                Status  = 'OK'
                Target  = 'Internet'
                Message = 'Destination accessible'
                Value   = 24
                Unit    = 'ms'
            }
        )
    }
}

$SummaryOK = [PSCustomObject]@{
    Total   = 40
    OK      = 31
    Warning = 0
    Error   = 0
    Unknown = 0
    Skipped = 9
    Info    = 0
}

$SummaryWarning = [PSCustomObject]@{
    Total   = 30
    OK      = 18
    Warning = 3
    Error   = 0
    Unknown = 0
    Skipped = 9
    Info    = 0
}

$SummaryError = [PSCustomObject]@{
    Total   = 30
    OK      = 16
    Warning = 3
    Error   = 2
    Unknown = 0
    Skipped = 9
    Info    = 0
}

$SummaryUnknown = [PSCustomObject]@{
    Total   = 30
    OK      = 19
    Warning = 0
    Error   = 0
    Unknown = 2
    Skipped = 9
    Info    = 0
}

# $Diagnostic.Summary = $SummaryError

$Html = Format-SDHtmlReport -Diagnostic $Diagnostic

$Html | Set-Content -Path ".\Reports\Templates\test.html" -Encoding UTF8

Invoke-Item ".\Reports\Templates\test.html"

# $AttentionSection = Format-SDHtmlAttentionSection -Diagnostic $Diagnostic

# $AttentionSection.Count
# $AttentionSection.Rows