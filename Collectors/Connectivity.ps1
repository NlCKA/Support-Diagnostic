function Invoke-SDICMPTest {
    param (
        [Parameter(Mandatory)][string]$Destination,
        [ValidateRange(1, 10)][int]$PacketsSent = 2,
        [ValidateRange(100, 10000)][int]$Timeout = 1000
    )

    $ResponseTimes = @()
    $PacketsReceived = 0
    $CollectionSucceeded = $false
    $ErrorMessage = $null
    $Ping = $null

    try {
        $Ping = New-Object System.Net.NetworkInformation.Ping

        for ($i = 0; $i -lt $PacketsSent; $i++) {
            $Reply = $Ping.Send($Destination, $Timeout)

            if ($Reply.Status -eq "Success") {
                $PacketsReceived++
                $ResponseTimes += $Reply.RoundtripTime
            }
        }

        $CollectionSucceeded = $true
    }
    catch {
        $ErrorMessage = $_.Exception.Message
    }
    finally {
        if ($null -ne $Ping) {
            $Ping.Dispose()
        }
    }

    $AverageResponseTime = $null
    $PacketLossPercentage = $null
    $Reachable = $null

    if ($CollectionSucceeded) {
        $Reachable = ($PacketsReceived -gt 0)

        $PacketLossPercentage = [math]::Round(
            (($PacketsSent - $PacketsReceived) / $PacketsSent) * 100,
            2
        )

        if ($PacketsReceived -gt 0) {
            $AverageResponseTime = [math]::Round(
                ($ResponseTimes | Measure-Object -Average).Average,
                2
            )
        }
    }

    [PSCustomObject]@{
        Destination             = $Destination
        CollectionSucceeded     = $CollectionSucceeded
        PacketsSent             = $PacketsSent
        PacketsReceived         = $PacketsReceived
        AverageResponseTime     = $AverageResponseTime
        PacketLossPercentage    = $PacketLossPercentage
        Reachable               = $Reachable
        ErrorMessage            = $ErrorMessage
    }
}


function Get-SDGatewayConnectivity {
    param (
        [Parameter(Mandatory)]$NetworkInfo,
        [ValidateRange(1, 10)][int]$PacketsSent = 2,
        [ValidateRange(100, 10000)][int]$Timeout = 1000
    )

    $ActiveAdapters = @(
        $NetworkInfo.Adapters | Where-Object {
            $_.InterfaceStatus -eq "Up" -and
            -not [string]::IsNullOrWhiteSpace(
                $_.InterfaceDefaultGateway
            )
        }
    )

    foreach ($Adapter in $ActiveAdapters) {
        $Result = Invoke-SDICMPTest `
            -Destination $Adapter.InterfaceDefaultGateway `
            -PacketsSent $PacketsSent `
            -Timeout $Timeout

        [PSCustomObject]@{
            InterfaceName           = $Adapter.InterfaceName
            Gateway                 = $Result.Destination
            CollectionSucceeded     = $Result.CollectionSucceeded
            PacketsSent             = $Result.PacketsSent
            PacketsReceived         = $Result.PacketsReceived
            AverageResponseTime     = $Result.AverageResponseTime
            PacketLossPercentage    = $Result.PacketLossPercentage
            Reachable               = $Result.Reachable
            ErrorMessage            = $Result.ErrorMessage
        }
    }
}


function Get-SDInternetConnectivity {
    param (
        [Parameter(Mandatory)][string]$Destination,
        [ValidateRange(1, 10)][int]$PacketsSent = 2,
        [ValidateRange(100, 10000)][int]$Timeout = 1000

    )

    Invoke-SDICMPTest `
        -Destination $Destination `
        -PacketsSent $PacketsSent `
        -Timeout $Timeout
}


function Get-SDDNSConnectivity {
    param (
        [string]$DomainName = "example.com"
    )

    $ResolvedAddresses = @()
    $ResolutionSucceeded = $null
    $ResolutionTime = $null
    $ErrorMessage = $null

    $Stopwatch = [System.Diagnostics.Stopwatch]::StartNew()

    try {
        $Results = Resolve-DnsName `
            -Name $DomainName `
            -Type A `
            -DnsOnly `
            -ErrorAction Stop

        $ResolvedAddresses = @(
            $Results |
                Where-Object { $_.IPAddress } |
                Select-Object -ExpandProperty IPAddress
        )

        $ResolutionSucceeded = ($ResolvedAddresses.Count -gt 0)
    }
    catch {
        $ErrorMessage = $_.Exception.Message

        if ($_.FullyQualifiedErrorId -like "DNS_ERROR_*") {
            $ResolutionSucceeded = $false
        }
    }
    finally {
        $Stopwatch.Stop()
        if ($ResolutionSucceeded) {
            $ResolutionTime = $Stopwatch.ElapsedMilliseconds
        }
    }

    [PSCustomObject]@{
        DomainName          = $DomainName
        ResolutionSucceeded = $ResolutionSucceeded
        ResolvedAddresses   = $ResolvedAddresses
        ResolutionTime      = $ResolutionTime
        ErrorMessage        = $ErrorMessage
    }
}