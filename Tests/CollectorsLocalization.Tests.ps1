$ErrorActionPreference = 'Stop'

. "$PSScriptRoot\TestHelpers.ps1"

Import-Module "$PSScriptRoot\..\SupportDiagnostic.psm1" -Force

$Module = Get-Module SupportDiagnostic
$PassedCount = 0
$FailedCount = 0

$SimulatedError = 'Simulated collection failure'

$TestCases = @(
    @{
        Name = 'System - Operating system'
        Collector = 'Get-SDSystemInfo'
        Failure = 'Win32_OperatingSystem'
        French = "Impossible de récupérer les informations du système d'exploitation"
        English = 'Unable to retrieve operating system information'
    }
    @{
        Name = 'System - Computer system'
        Collector = 'Get-SDSystemInfo'
        Failure = 'Win32_ComputerSystem'
        French = 'Impossible de récupérer les informations système du poste'
        English = 'Unable to retrieve computer system information'
    }
    @{
        Name = 'System - BIOS'
        Collector = 'Get-SDSystemInfo'
        Failure = 'Win32_BIOS'
        French = 'Impossible de récupérer les informations BIOS'
        English = 'Unable to retrieve BIOS information'
    }
    @{
        Name = 'Hardware - Processor'
        Collector = 'Get-SDHardwareInfo'
        Failure = 'Win32_Processor'
        French = 'Impossible de récupérer les informations du processeur'
        English = 'Unable to retrieve processor information'
    }
    @{
        Name = 'Hardware - Operating system'
        Collector = 'Get-SDHardwareInfo'
        Failure = 'Win32_OperatingSystem'
        French = "Impossible de récupérer les informations du système d'exploitation"
        English = 'Unable to retrieve operating system information'
    }
    @{
        Name = 'Hardware - Volumes'
        Collector = 'Get-SDHardwareInfo'
        Failure = 'Get-Volume'
        French = 'Impossible de récupérer les informations des volumes'
        English = 'Unable to retrieve storage volume information'
    }
    @{
        Name = 'Network - Adapters'
        Collector = 'Get-SDNetworkInfo'
        Failure = 'Get-NetAdapter'
        French = 'Impossible de récupérer les informations des adaptateurs réseau'
        English = 'Unable to retrieve network adapter information'
    }
    @{
        Name = 'Network - Default routes'
        Collector = 'Get-SDNetworkInfo'
        Failure = 'Get-NetRoute'
        French = 'Impossible de récupérer les informations des routes par défaut'
        English = 'Unable to retrieve default route information'
    }
    @{
        Name = 'Network - DNS'
        Collector = 'Get-SDNetworkInfo'
        Failure = 'Get-DnsClientServerAddress'
        French = 'Impossible de récupérer les informations DNS'
        English = 'Unable to retrieve DNS information'
    }
    @{
        Name = 'Network - IP configuration'
        Collector = 'Get-SDNetworkInfo'
        Failure = 'Get-NetIPConfiguration'
        French = "Impossible de récupérer les informations de l'interface réseau"
        English = 'Unable to retrieve network interface information'
    }
    @{
        Name = 'Network - DHCP'
        Collector = 'Get-SDNetworkInfo'
        Failure = 'Get-NetIPInterface'
        French = 'Impossible de récupérer les informations DHCP'
        English = 'Unable to retrieve DHCP information'
    }
    @{
        Name = 'Services - Collection'
        Collector = 'Get-SDServiceInfo'
        Failure = 'Win32_Service'
        French = 'Impossible de récupérer les informations des services'
        English = 'Unable to retrieve service information'
    }
    @{
        Name = 'Event logs - Collection'
        Collector = 'Get-SDEventLogInfo'
        Failure = 'Get-WinEvent'
        French = "Impossible de récupérer les journaux d'événements Windows"
        English = 'Unable to retrieve Windows event logs'
    }
)

function Invoke-SDCollectorTest {
    param (
        [string]$Collector,
        [string]$Failure,
        [string]$Language
    )

    & $Module {
        param (
            $Collector,
            $Failure,
            $Language,
            $SimulatedError
        )

        $Localization = Get-SDLocalization `
            -Language $Language `
            -FallbackLanguage 'en-US'

        # --------------------------------------------------
        # CIM mocks
        # --------------------------------------------------

        function Get-CimInstance {
            param (
                [string]$ClassName,
                $ErrorAction
            )

            if ($ClassName -eq $Failure) {
                throw $SimulatedError
            }

            switch ($ClassName) {
                'Win32_OperatingSystem' {
                    [PSCustomObject]@{
                        Caption = 'Windows 11 Pro'
                        Version = '10.0.26100'
                        BuildNumber = '26100'
                        OSArchitecture = '64-bit'
                        LastBootUpTime = (Get-Date).AddHours(-12)
                        TotalVisibleMemorySize = 16777216
                        FreePhysicalMemory = 8388608
                    }
                }

                'Win32_ComputerSystem' {
                    [PSCustomObject]@{
                        Manufacturer = 'Demo Manufacturer'
                        Model = 'Demo Workstation'
                    }
                }

                'Win32_BIOS' {
                    [PSCustomObject]@{
                        SerialNumber = 'DEMO-SN-001'
                        BIOSVersion = '1.0.0'
                    }
                }

                'Win32_Processor' {
                    [PSCustomObject]@{
                        Name = 'Demo Processor'
                        NumberOfCores = 8
                        NumberOfLogicalProcessors = 16
                    }
                }

                'Win32_Service' {
                    [PSCustomObject]@{
                        Name = 'Dhcp'
                        DisplayName = 'DHCP Client'
                        State = 'Running'
                        Status = 'OK'
                        StartMode = 'Auto'
                        ProcessId = 1234
                        ExitCode = 0
                    }
                }

                default {
                    throw "Unexpected CIM class: $ClassName"
                }
            }
        }

        # --------------------------------------------------
        # Storage mock
        # --------------------------------------------------

        function Get-Volume {
            param ($ErrorAction)

            if ($Failure -eq 'Get-Volume') {
                throw $SimulatedError
            }

            [PSCustomObject]@{
                DriveLetter = 'C'
                Size = 500GB
                SizeRemaining = 250GB
            }
        }

        # --------------------------------------------------
        # Network mocks
        # --------------------------------------------------

        function Get-NetAdapter {
            param ($ErrorAction)

            if ($Failure -eq 'Get-NetAdapter') {
                throw $SimulatedError
            }

            [PSCustomObject]@{
                ifIndex = 10
                Name = 'Demo Ethernet'
                InterfaceDescription = 'Demo Network Adapter'
                Status = 'Up'
            }
        }

        function Get-NetRoute {
            param (
                $AddressFamily,
                $ErrorAction
            )

            if ($Failure -eq 'Get-NetRoute') {
                throw $SimulatedError
            }

            [PSCustomObject]@{
                DestinationPrefix = '0.0.0.0/0'
                InterfaceIndex = 10
                NextHop = '192.0.2.1'
            }
        }

        function Get-DnsClientServerAddress {
            param (
                $InterfaceIndex,
                $AddressFamily,
                $ErrorAction
            )

            if ($Failure -eq 'Get-DnsClientServerAddress') {
                throw $SimulatedError
            }

            [PSCustomObject]@{
                ServerAddresses = @('192.0.2.53')
            }
        }

        function Get-NetIPConfiguration {
            param (
                $InterfaceIndex,
                $ErrorAction
            )

            if ($Failure -eq 'Get-NetIPConfiguration') {
                throw $SimulatedError
            }

            [PSCustomObject]@{
                IPv4Address = [PSCustomObject]@{
                    IPAddress = '192.0.2.10'
                    PrefixLength = 24
                }

                IPv4DefaultGateway = [PSCustomObject]@{
                    NextHop = '192.0.2.1'
                }
            }
        }

        function Get-NetIPInterface {
            param (
                $InterfaceIndex,
                $AddressFamily,
                $ErrorAction
            )

            if ($Failure -eq 'Get-NetIPInterface') {
                throw $SimulatedError
            }

            [PSCustomObject]@{
                Dhcp = 'Enabled'
            }
        }

        # --------------------------------------------------
        # Event logs mock
        # --------------------------------------------------

        function Get-WinEvent {
            param (
                $FilterHashtable,
                $ErrorAction
            )

            if ($Failure -eq 'Get-WinEvent') {
                throw $SimulatedError
            }

            if ($Failure -eq 'NoMatchingEventsFound') {
                $Exception = New-Object `
                    System.Exception `
                    'No matching events found.'

                $ErrorRecord = New-Object `
                    System.Management.Automation.ErrorRecord `
                    -ArgumentList @(
                        $Exception,
                        'NoMatchingEventsFound',
                        [System.Management.Automation.ErrorCategory]::ObjectNotFound,
                        $null
                    )

                throw $ErrorRecord
            }

            [PSCustomObject]@{
                ID = 1000
                LogName = 'Application'
                ProviderName = 'DemoProvider'
                Level = 2
                LevelDisplayName = 'Error'
                TimeCreated = (Get-Date).AddHours(-1)
                Message = 'Simulated application error.'
            }
        }

        # --------------------------------------------------
        # Execute collector and capture warning stream
        # --------------------------------------------------

        $Output = @(
            & $Collector -Localization $Localization 3>&1
        )

        $Warnings = @(
            $Output | Where-Object {
                $_ -is [System.Management.Automation.WarningRecord]
            }
        )

        $Data = @(
            $Output | Where-Object {
                $_ -isnot [System.Management.Automation.WarningRecord]
            }
        )

        [PSCustomObject]@{
            Warnings = $Warnings
            Data = $Data
        }

    } $Collector $Failure $Language $SimulatedError
}

function Assert-CollectorTest {
    param (
        [string]$TestName,
        $ExpectedResult,
        $ActualResult
    )

    $Passed = Assert-SDTestResult `
        -TestName $TestName `
        -ExpectedResult $ExpectedResult `
        -ActualResult $ActualResult

    if ($Passed) {
        $script:PassedCount++
    } else {
        $script:FailedCount++
    }
}

# --------------------------------------------------
# 1. Localized collection failures
# --------------------------------------------------

foreach ($Language in @('fr-FR', 'en-US')) {
    Write-Host "`n[TEST] Collector warnings - $Language" `
        -ForegroundColor Cyan

    foreach ($Case in $TestCases) {
        $Result = Invoke-SDCollectorTest `
            -Collector $Case.Collector `
            -Failure $Case.Failure `
            -Language $Language

        $TestName = "$Language - $($Case.Name)"

        $ExpectedMessage = if ($Language -eq 'fr-FR') {
            "$($Case.French) : $SimulatedError"
        } else {
            "$($Case.English): $SimulatedError"
        }

        Assert-CollectorTest `
            -TestName "$TestName - Warning count" `
            -ExpectedResult 1 `
            -ActualResult $Result.Warnings.Count

        $ActualMessage = if ($Result.Warnings.Count -gt 0) {
            $Result.Warnings[0].Message
        } else {
            $null
        }

        Assert-CollectorTest `
            -TestName "$TestName - Warning message" `
            -ExpectedResult $ExpectedMessage `
            -ActualResult $ActualMessage

        Assert-CollectorTest `
            -TestName "$TestName - Data object count" `
            -ExpectedResult 1 `
            -ActualResult $Result.Data.Count
    }
}

# --------------------------------------------------
# 2. Successful collections
# --------------------------------------------------

foreach ($Language in @('fr-FR', 'en-US')) {
    Write-Host "`n[TEST] Successful collections - $Language" `
        -ForegroundColor Cyan

    foreach ($Collector in @(
        'Get-SDSystemInfo',
        'Get-SDHardwareInfo',
        'Get-SDNetworkInfo',
        'Get-SDServiceInfo',
        'Get-SDEventLogInfo'
    )) {
        $Result = Invoke-SDCollectorTest `
            -Collector $Collector `
            -Failure '' `
            -Language $Language

        Assert-CollectorTest `
            -TestName "$Language - $Collector - No warnings" `
            -ExpectedResult 0 `
            -ActualResult $Result.Warnings.Count

        Assert-CollectorTest `
            -TestName "$Language - $Collector - Data object count" `
            -ExpectedResult 1 `
            -ActualResult $Result.Data.Count
    }
}

# --------------------------------------------------
# 3. Collection status after failures
# --------------------------------------------------

$StatusCases = @(
    @{
        Collector = 'Get-SDHardwareInfo'
        Failure = 'Win32_Processor'
        Property = 'ProcessorCollectionSucceeded'
    }
    @{
        Collector = 'Get-SDHardwareInfo'
        Failure = 'Win32_OperatingSystem'
        Property = 'MemoryCollectionSucceeded'
    }
    @{
        Collector = 'Get-SDHardwareInfo'
        Failure = 'Get-Volume'
        Property = 'VolumeCollectionSucceeded'
    }
    @{
        Collector = 'Get-SDNetworkInfo'
        Failure = 'Get-NetAdapter'
        Property = 'AdapterCollectionSucceeded'
    }
    @{
        Collector = 'Get-SDNetworkInfo'
        Failure = 'Get-NetRoute'
        Property = 'RouteCollectionSucceeded'
    }
    @{
        Collector = 'Get-SDServiceInfo'
        Failure = 'Win32_Service'
        Property = 'CollectionSucceed'
    }
    @{
        Collector = 'Get-SDEventLogInfo'
        Failure = 'Get-WinEvent'
        Property = 'CollectionSucceeded'
    }
)

foreach ($Language in @('fr-FR', 'en-US')) {
    Write-Host "`n[TEST] Collection status - $Language" `
        -ForegroundColor Cyan

    foreach ($Case in $StatusCases) {
        $Result = Invoke-SDCollectorTest `
            -Collector $Case.Collector `
            -Failure $Case.Failure `
            -Language $Language

        $Data = $Result.Data[0]
        $Property = $Case.Property

        Assert-CollectorTest `
            -TestName "$Language - $Property" `
            -ExpectedResult $false `
            -ActualResult $Data.$Property
    }
}

# --------------------------------------------------
# 4. Event logs - No matching events
# --------------------------------------------------

foreach ($Language in @('fr-FR', 'en-US')) {
    Write-Host "`n[TEST] No matching events - $Language" `
        -ForegroundColor Cyan

    $Result = Invoke-SDCollectorTest `
        -Collector 'Get-SDEventLogInfo' `
        -Failure 'NoMatchingEventsFound' `
        -Language $Language

    Assert-CollectorTest `
        -TestName "$Language - No matching events - Warning count" `
        -ExpectedResult 0 `
        -ActualResult $Result.Warnings.Count

    Assert-CollectorTest `
        -TestName "$Language - No matching events - Collection succeeded" `
        -ExpectedResult $true `
        -ActualResult $Result.Data[0].CollectionSucceeded

    Assert-CollectorTest `
        -TestName "$Language - No matching events - Event count" `
        -ExpectedResult 0 `
        -ActualResult $Result.Data[0].Events.Count
}

# --------------------------------------------------
# 5. Language-independent collected data
# --------------------------------------------------

Write-Host "`n[TEST] Language-independent data" `
    -ForegroundColor Cyan

foreach ($Collector in @(
    'Get-SDSystemInfo',
    'Get-SDHardwareInfo',
    'Get-SDNetworkInfo',
    'Get-SDServiceInfo',
    'Get-SDEventLogInfo'
)) {
    $French = Invoke-SDCollectorTest `
        -Collector $Collector `
        -Failure '' `
        -Language 'fr-FR'

    $English = Invoke-SDCollectorTest `
        -Collector $Collector `
        -Failure '' `
        -Language 'en-US'

    $FrenchData = $French.Data[0]
    $EnglishData = $English.Data[0]

    # Exclude values that depend on the execution time.

    if ($Collector -eq 'Get-SDSystemInfo') {
        foreach ($Property in @('UpTime', 'LastBootTime')) {
            $FrenchData.PSObject.Properties.Remove($Property)
            $EnglishData.PSObject.Properties.Remove($Property)
        }
    }

    if ($Collector -eq 'Get-SDEventLogInfo') {
        $FrenchData.PSObject.Properties.Remove('StartTime')
        $EnglishData.PSObject.Properties.Remove('StartTime')

        foreach ($EventRecord in $FrenchData.Events) {
            $EventRecord.PSObject.Properties.Remove('EventTimeCreation')
        }

        foreach ($EventRecord in $EnglishData.Events) {
            $EventRecord.PSObject.Properties.Remove('EventTimeCreation')
        }
    }

    $FrenchJson = ConvertTo-Json `
        -InputObject $FrenchData `
        -Depth 10 `
        -Compress

    $EnglishJson = ConvertTo-Json `
        -InputObject $EnglishData `
        -Depth 10 `
        -Compress

    Assert-CollectorTest `
        -TestName "$Collector - Identical data in both languages" `
        -ExpectedResult $FrenchJson `
        -ActualResult $EnglishJson
}

# --------------------------------------------------
# Summary
# --------------------------------------------------

$TotalCount = $PassedCount + $FailedCount

Write-Host "`n========================================"
Write-Host "Collectors Localization - Test Summary"
Write-Host "========================================"

Write-Host "Total  : $TotalCount"
Write-Host "Passed : $PassedCount" -ForegroundColor Green

$FailureColor = if ($FailedCount -gt 0) {
    'Red'
} else {
    'Green'
}

Write-Host "Failed : $FailedCount" `
    -ForegroundColor $FailureColor

if ($FailedCount -gt 0) {
    throw "$FailedCount collector localization test(s) failed."
}

Write-Host "`nAll collector localization tests passed." `
    -ForegroundColor Green