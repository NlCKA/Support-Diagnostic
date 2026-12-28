
$ErrorActionPreference = "Stop"

. "$PSScriptRoot\..\Core\Result.ps1"
. "$PSScriptRoot\..\Core\Thresholds.ps1"
. "$PSScriptRoot\..\Core\Rules\Hardware.ps1"
. "$PSScriptRoot\..\Core\Rules\Network.ps1"
. "$PSScriptRoot\..\Core\Rules\Services.ps1"
. "$PSScriptRoot\..\Core\Rules\EventLogs.ps1"
. "$PSScriptRoot\..\Core\Rules\Connectivity.ps1"
. "$PSScriptRoot\..\Core\Diagnostic.ps1"
. "$PSScriptRoot\TestHelpers.ps1"


# Memory rules

$MemoryCases = @(
    @{ Value = 50; Status = "OK"; Key = "NormalUsage" }
    @{ Value = 80; Status = "Warning"; Key = "HighUsage" }
    @{ Value = 95; Status = "Error"; Key = "CriticalUsage" }
    @{ Value = $null; Status = "Unknown"; Key = "UnknownUsage" }
)

foreach ($Case in $MemoryCases) {
    $ActualResult = Test-SDMemoryRule -Value $Case.Value

    Compare-SDTestResults `
        -TestName "Memory: $($Case.Key)" `
        -ExpectedResult ([PSCustomObject]@{
            ID = "MEMORY_USED"
            Status = $Case.Status
            Target = "RAM"
            Value = $(if ($null -ne $Case.Value) {
                [double]$Case.Value
            })
            Unit = "%"
            WarningThreshold = [double]80
            ErrorThreshold = [double]90
            MessageKey = "Rules.Hardware.Memory.$($Case.Key)"
        }) `
        -ActualResult $ActualResult
}


# Storage rules

$StorageCases = @(
    @{ Value = 50; Status = "OK"; Key = "SufficientSpace" }
    @{ Value = 20; Status = "OK"; Key = "SufficientSpace" }
    @{ Value = 15; Status = "Warning"; Key = "LowSpace" }
    @{ Value = 10; Status = "Warning"; Key = "LowSpace" }
    @{ Value = 5; Status = "Error"; Key = "CriticalSpace" }
    @{ Value = $null; Status = "Unknown"; Key = "UnknownStatus" }
)

foreach ($Case in $StorageCases) {
    $ActualResult = Test-SDStorageRule `
        -Value $Case.Value `
        -VolumeLetter "C"

    Compare-SDTestResults `
        -TestName "Storage: $($Case.Key), value $($Case.Value)" `
        -ExpectedResult ([PSCustomObject]@{
            ID = "STORAGE_FREE_SPACE"
            Status = $Case.Status
            Target = "C:"
            Volume = "C"
            Value = $(if ($null -ne $Case.Value) {
                [double]$Case.Value
            })
            Unit = "%"
            WarningThreshold = [double]20
            ErrorThreshold = [double]10
            MessageKey = "Rules.Hardware.Storage.$($Case.Key)"
        }) `
        -ActualResult $ActualResult
}


# APIPA rules

$APIPACases = @(
    @{
        Value = "192.0.2.10"
        InterfaceStatus = "Up"
        Status = "OK"
        Key = "APIPA.NotDetected"
    }
    @{
        Value = "169.254.10.20"
        InterfaceStatus = "Up"
        Status = "Warning"
        Key = "APIPA.Detected"
    }
    @{
        Value = "invalid"
        InterfaceStatus = "Up"
        Status = "Unknown"
        Key = "APIPA.InvalidAddress"
    }
    @{
        Value = ""
        InterfaceStatus = "Up"
        Status = "Unknown"
        Key = "APIPA.InvalidAddress"
    }
    @{
        Value = "2001:db8::1"
        InterfaceStatus = "Up"
        Status = "Unknown"
        Key = "APIPA.NotIPv4"
    }
    @{
        Value = ""
        InterfaceStatus = "Disconnected"
        Status = "Skipped"
        Key = "Common.InactiveInterface"
    }
    @{
        Value = ""
        InterfaceStatus = "Unknown"
        Status = "Unknown"
        Key = "Common.UnknownInterfaceStatus"
    }
)

foreach ($Case in $APIPACases) {
    $ActualResult = Test-SDAPIPARule `
        -Value $Case.Value `
        -InterfaceName "Demo Ethernet" `
        -InterfaceStatus $Case.InterfaceStatus

    Compare-SDTestResults `
        -TestName "APIPA: $($Case.Key)" `
        -ExpectedResult ([PSCustomObject]@{
            ID = "NETWORK_APIPA"
            Status = $Case.Status
            Target = "Demo Ethernet"
            Value = $Case.Value
            MessageKey = "Rules.Network.$($Case.Key)"
        }) `
        -ActualResult $ActualResult
}


# Gateway rules

$GatewayCases = @(
    @{
        Gateway = "192.0.2.1"
        Expected = $true
        InterfaceStatus = "Up"
        Status = "OK"
        Key = "Gateway.Configured"
    }
    @{
        Gateway = ""
        Expected = $true
        InterfaceStatus = "Up"
        Status = "Warning"
        Key = "Gateway.Missing"
    }
    @{
        Gateway = ""
        Expected = $false
        InterfaceStatus = "Up"
        Status = "OK"
        Key = "Gateway.NotRequired"
    }
    @{
        Gateway = ""
        Expected = $null
        InterfaceStatus = "Up"
        Status = "Unknown"
        Key = "Gateway.UnknownRequirement"
    }
    @{
        Gateway = ""
        Expected = $null
        InterfaceStatus = "Disconnected"
        Status = "Skipped"
        Key = "Common.InactiveInterface"
    }
    @{
        Gateway = ""
        Expected = $null
        InterfaceStatus = "Unknown"
        Status = "Unknown"
        Key = "Gateway.UnknownInterfaceStatus"
    }
)

foreach ($Case in $GatewayCases) {
    $ActualResult = Test-SDGatewayRule `
        -InterfaceName "Demo Ethernet" `
        -InterfaceStatus $Case.InterfaceStatus `
        -DefaultGateway $Case.Gateway `
        -GatewayExpected $Case.Expected

    Compare-SDTestResults `
        -TestName "Gateway: $($Case.Key)" `
        -ExpectedResult ([PSCustomObject]@{
            ID = "NETWORK_GATEWAY"
            Status = $Case.Status
            Target = "Demo Ethernet"
            Value = $Case.Gateway
            MessageKey = "Rules.Network.$($Case.Key)"
        }) `
        -ActualResult $ActualResult
}


# Default route rules

$RouteCases = @(
    @{
        Gateway = "192.0.2.1"
        HasRoute = $true
        InterfaceStatus = "Up"
        Status = "OK"
        Key = "DefaultRoute.Configured"
    }
    @{
        Gateway = "192.0.2.1"
        HasRoute = $false
        InterfaceStatus = "Up"
        Status = "Warning"
        Key = "DefaultRoute.Missing"
    }
    @{
        Gateway = ""
        HasRoute = $true
        InterfaceStatus = "Up"
        Status = "Info"
        Key = "DefaultRoute.WithoutGateway"
    }
    @{
        Gateway = ""
        HasRoute = $false
        InterfaceStatus = "Up"
        Status = "Info"
        Key = "DefaultRoute.NotConfigured"
    }
    @{
        Gateway = ""
        HasRoute = $null
        InterfaceStatus = "Up"
        Status = "Unknown"
        Key = "DefaultRoute.UnknownPresence"
    }
    @{
        Gateway = ""
        HasRoute = $null
        InterfaceStatus = "Disconnected"
        Status = "Skipped"
        Key = "Common.InactiveInterface"
    }
    @{
        Gateway = ""
        HasRoute = $null
        InterfaceStatus = "Unknown"
        Status = "Unknown"
        Key = "Common.UnknownInterfaceStatus"
    }
)

foreach ($Case in $RouteCases) {
    $ActualResult = Test-SDDefaultRouteRule `
        -InterfaceName "Demo Ethernet" `
        -InterfaceStatus $Case.InterfaceStatus `
        -DefaultGateway $Case.Gateway `
        -HasDefaultRoute $Case.HasRoute

    Compare-SDTestResults `
        -TestName "Default route: $($Case.Key)" `
        -ExpectedResult ([PSCustomObject]@{
            ID = "NETWORK_DEFAULT_ROUTE"
            Status = $Case.Status
            Target = "Demo Ethernet"
            Value = $Case.Gateway
            HasDefaultRoute = $Case.HasRoute
            MessageKey = "Rules.Network.$($Case.Key)"
        }) `
        -ActualResult $ActualResult
}


# Service rules

$ServiceCases = @(
    @{ Exists = $true; Mode = "Auto"; State = "Running"; Status = "OK"; Key = "AutoRunning" }
    @{ Exists = $true; Mode = "Auto"; State = "Stopped"; Status = "Warning"; Key = "AutoStopped" }
    @{ Exists = $true; Mode = "Manual"; State = "Running"; Status = "OK"; Key = "ManualRunning" }
    @{ Exists = $true; Mode = "Manual"; State = "Stopped"; Status = "OK"; Key = "ManualStopped" }
    @{ Exists = $true; Mode = "Disabled"; State = "Stopped"; Status = "Info"; Key = "Disabled" }
    @{ Exists = $true; Mode = "Auto"; State = "Start Pending"; Status = "Info"; Key = "StartPending" }
    @{ Exists = $true; Mode = "Auto"; State = "Stop Pending"; Status = "Info"; Key = "StopPending" }
    @{ Exists = $false; Mode = $null; State = $null; Status = "Info"; Key = "NotFound" }
    @{ Exists = $null; Mode = $null; State = $null; Status = "Unknown"; Key = "UnknownState" }
    @{ Exists = $true; Mode = "Auto"; State = "Paused"; Status = "Unknown"; Key = "UnknownState" }
)

foreach ($Case in $ServiceCases) {
    $MockService = [PSCustomObject]@{
        ServiceName = "DemoService"
        ServiceExists = $Case.Exists
        ServiceStartMode = $Case.Mode
        ServiceState = $Case.State
    }

    $ActualResult = Test-SDServiceRule -Service $MockService

    Compare-SDTestResults `
        -TestName "Service: $($Case.Key)" `
        -ExpectedResult ([PSCustomObject]@{
            ID = "SERVICE_STATE"
            Status = $Case.Status
            Target = "DemoService"
            Value = $Case.State
            MessageKey = "Rules.Services.$($Case.Key)"
        }) `
        -ActualResult $ActualResult
}


# Event log rules

$MockEvents = @(
    [PSCustomObject]@{
        EventID = 41
        EventProvider = "Microsoft-Windows-Kernel-Power"
        EventLogName = "System"
    }

    [PSCustomObject]@{
        EventID = 6008
        EventProvider = "EventLog"
        EventLogName = "System"
    }

    1..3 | ForEach-Object {
        [PSCustomObject]@{
            EventID = 18
            EventProvider = "Microsoft-Windows-WHEA-Logger"
            EventLogName = "System"
        }
    }

    1..5 | ForEach-Object {
        [PSCustomObject]@{
            EventID = 7
            EventProvider = "disk"
            EventLogName = "System"
        }
    }

    1..6 | ForEach-Object {
        [PSCustomObject]@{
            EventID = 1000
            EventProvider = "Application Error"
            EventLogName = "Application"
        }
    }
)

$EventCases = @(
    @{
        Rule = "Test-SDUnexpectedShutdownRule"
        ID = "EVENT_UNEXPECTED_SHUTDOWN"
        Target = "Arrêts système"
        Key = "UnexpectedShutdown"
        Count = 2
        Unit = "events"
    }
    @{
        Rule = "Test-SDHardwareEventRule"
        ID = "EVENT_HARDWARE_ERROR"
        Target = "Matériel"
        Key = "HardwareError"
        Count = 3
        Unit = "events"
    }
    @{
        Rule = "Test-SDStorageEventRule"
        ID = "EVENT_STORAGE_ERROR"
        Target = "Stockage"
        Key = "StorageError"
        Count = 5
        Unit = "events"
    }
    @{
        Rule = "Test-SDApplicationCrashRule"
        ID = "EVENT_APPLICATION_CRASH"
        Target = "Applications"
        Key = "ApplicationCrash"
        Count = 6
        Unit = "events"
    }
    @{
        Rule = "Test-SDRecurringEventRule"
        ID = "EVENT_RECURRING_ERROR"
        Target = "Erreurs récurrentes"
        Key = "RecurringError"
        Count = 2
        Unit = "groups"
    }
)

foreach ($Case in $EventCases) {
    $Rule = $Case.Rule

    $RuleParameters = @{}
    if ($Case.ID -eq "EVENT_RECURRING_ERROR") {
        $RuleParameters.Threshold = 5
    }

    foreach ($Detected in @($true, $false)) {
        if ($Detected) {
            $ActualResult = & $Rule -Events $MockEvents @RuleParameters
            $ExpectedStatus = "Warning"
            $ExpectedCount = $Case.Count
            $Suffix = "Detected"
        }
        else {
            $ActualResult = & $Rule -Events @() @RuleParameters
            $ExpectedStatus = "OK"
            $ExpectedCount = 0
            $Suffix = "NotDetected"
        }

        $ExpectedResult = [PSCustomObject]@{
            ID = $Case.ID
            Status = $ExpectedStatus
            Target = $Case.Target
            TargetKey = "Rules.EventLogs.$($Case.Key).Target"
            Value = $ExpectedCount
            Unit = $Case.Unit
            MessageKey = "Rules.EventLogs.$($Case.Key).$Suffix"
        }

        if ($Case.ID -eq "EVENT_RECURRING_ERROR") {
            $ExpectedResult | Add-Member `
                -MemberType NoteProperty `
                -Name "Threshold" `
                -Value 5
        }

        Compare-SDTestResults `
            -TestName "Event: $($Case.Key).$Suffix" `
            -ExpectedResult $ExpectedResult `
            -ActualResult $ActualResult
    }
}


# ICMP and latency rules

$ICMPCases = @(
    @{
        Collected = $true
        Reachable = $true
        Loss = 0
        Latency = 25
        ICMPStatus = "OK"
        ICMPKey = "Reachable"
        LatencyStatus = "OK"
        LatencyKey = "Normal"
    }
    @{
        Collected = $true
        Reachable = $true
        Loss = 50
        Latency = 200
        ICMPStatus = "Warning"
        ICMPKey = "PacketLoss"
        LatencyStatus = "Warning"
        LatencyKey = "High"
    }
    @{
        Collected = $true
        Reachable = $true
        Loss = 0
        Latency = 600
        ICMPStatus = "OK"
        ICMPKey = "Reachable"
        LatencyStatus = "Error"
        LatencyKey = "Critical"
    }
    @{
        Collected = $true
        Reachable = $false
        Loss = 100
        Latency = $null
        ICMPStatus = "Warning"
        ICMPKey = "Unreachable"
        LatencyStatus = "Skipped"
        LatencyKey = "Skipped"
    }
    @{
        Collected = $false
        Reachable = $null
        Loss = $null
        Latency = $null
        ICMPStatus = "Unknown"
        ICMPKey = "TestFailed"
        LatencyStatus = "Unknown"
        LatencyKey = "Unknown"
    }
    @{
        Collected = $true
        Reachable = $true
        Loss = 0
        Latency = $null
        ICMPStatus = "OK"
        ICMPKey = "Reachable"
        LatencyStatus = "Unknown"
        LatencyKey = "Unknown"
    }
    @{
        Collected = $true
        Reachable = $true
        Loss = 0
        Latency = 150
        ICMPStatus = "OK"
        ICMPKey = "Reachable"
        LatencyStatus = "Warning"
        LatencyKey = "High"
    }
    @{
        Collected = $true
        Reachable = $true
        Loss = 0
        Latency = 500
        ICMPStatus = "OK"
        ICMPKey = "Reachable"
        LatencyStatus = "Error"
        LatencyKey = "Critical"
    }
)

foreach ($Case in $ICMPCases) {
    $MockResult = [PSCustomObject]@{
        CollectionSucceeded = $Case.Collected
        Reachable = $Case.Reachable
        PacketLossPercentage = $Case.Loss
        AverageResponseTime = $Case.Latency
    }

    $ActualResult = Test-SDICMPConnectivityRule `
        -Result $MockResult `
        -ID "CONNECTIVITY_INTERNET" `
        -Target "Internet"

    Compare-SDTestResults `
        -TestName "ICMP: $($Case.ICMPKey)" `
        -ExpectedResult ([PSCustomObject]@{
            ID = "CONNECTIVITY_INTERNET"
            Status = $Case.ICMPStatus
            Target = "Internet"
            Value = $Case.Loss
            Unit = "%"
            MessageKey = "Rules.Connectivity.ICMP.$($Case.ICMPKey)"
        }) `
        -ActualResult $ActualResult

    $ActualResult = Test-SDICMPLatencyRule `
        -Result $MockResult `
        -ID "CONNECTIVITY_INTERNET_LATENCY" `
        -Target "Internet" `
        -WarningThreshold 150 `
        -ErrorThreshold 500

    Compare-SDTestResults `
        -TestName "Latency: $($Case.LatencyKey)" `
        -ExpectedResult ([PSCustomObject]@{
            ID = "CONNECTIVITY_INTERNET_LATENCY"
            Status = $Case.LatencyStatus
            Target = "Internet"
            Value = $Case.Latency
            Unit = "ms"
            WarningThreshold = [double]150
            ErrorThreshold = [double]500
            MessageKey = "Rules.Connectivity.Latency.$($Case.LatencyKey)"
        }) `
        -ActualResult $ActualResult
}


# DNS rules

$DNSCases = @(
    @{ Resolved = $true; Time = 15; Status = "OK"; Key = "Resolved" }
    @{ Resolved = $false; Time = $null; Status = "Warning"; Key = "ResolutionFailed" }
    @{ Resolved = $null; Time = $null; Status = "Unknown"; Key = "UnknownResult" }
)

foreach ($Case in $DNSCases) {
    $MockResult = [PSCustomObject]@{
        ResolutionSucceeded = $Case.Resolved
        ResolutionTime = $Case.Time
    }

    $ActualResult = Test-SDDNSConnectivityRule -Result $MockResult

    Compare-SDTestResults `
        -TestName "DNS: $($Case.Key)" `
        -ExpectedResult ([PSCustomObject]@{
            ID = "CONNECTIVITY_DNS"
            Status = $Case.Status
            Target = "DNS"
            Value = $Case.Time
            Unit = "ms"
            MessageKey = "Rules.Connectivity.DNS.$($Case.Key)"
        }) `
        -ActualResult $ActualResult
}


# Connectivity analysis

$MockInternet = [PSCustomObject]@{
    CollectionSucceeded = $true
    Reachable = $true
    PacketLossPercentage = 0
    AverageResponseTime = 25
}

$MockDNS = [PSCustomObject]@{
    ResolutionSucceeded = $true
    ResolutionTime = 15
}

$ActualResults = @(Invoke-SDConnectivityAnalysis `
    -GatewayConnectivity @() `
    -InternetConnectivity $MockInternet `
    -DNSConnectivity $MockDNS `
    -LatencyWarningThreshold 150 `
    -LatencyErrorThreshold 500)

if (-not (Assert-SDTestResult `
    -TestName "Connectivity without gateway result count" `
    -ExpectedResult 4 `
    -ActualResult $ActualResults.Count)) {
    throw "Invalid connectivity result count."
}

Compare-SDTestResults `
    -TestName "Missing gateway" `
    -ExpectedResult ([PSCustomObject]@{
        ID = "CONNECTIVITY_GATEWAY"
        Status = "Unknown"
        Target = "Passerelle"
        TargetKey = "Rules.Connectivity.Gateway.Target"
        MessageKey = "Rules.Connectivity.Gateway.NotAvailable"
    }) `
    -ActualResult $ActualResults[0]

$ExpectedIDs = @(
    "CONNECTIVITY_GATEWAY"
    "CONNECTIVITY_INTERNET"
    "CONNECTIVITY_INTERNET_LATENCY"
    "CONNECTIVITY_DNS"
)

if (-not (Assert-SDTestResult `
    -TestName "Connectivity result order" `
    -ExpectedResult ($ExpectedIDs -join ",") `
    -ActualResult ($ActualResults.ID -join ","))) {
    throw "Invalid connectivity result order."
}

$MockGateway = [PSCustomObject]@{
    InterfaceName = "Demo Ethernet"
    Gateway = "192.0.2.1"
    CollectionSucceeded = $true
    Reachable = $true
    PacketLossPercentage = 0
    AverageResponseTime = 2
}

$ActualResults = @(Invoke-SDConnectivityAnalysis `
    -GatewayConnectivity @($MockGateway) `
    -InternetConnectivity $MockInternet `
    -DNSConnectivity $MockDNS `
    -LatencyWarningThreshold 150 `
    -LatencyErrorThreshold 500)

if (-not (Assert-SDTestResult `
    -TestName "Connectivity with gateway result count" `
    -ExpectedResult 5 `
    -ActualResult $ActualResults.Count)) {
    throw "Invalid connectivity result count."
}

Compare-SDTestResults `
    -TestName "Gateway connectivity" `
    -ExpectedResult ([PSCustomObject]@{
        ID = "CONNECTIVITY_GATEWAY"
        Status = "OK"
        Target = "Demo Ethernet"
        MessageKey = "Rules.Connectivity.ICMP.Reachable"
    }) `
    -ActualResult $ActualResults[0]

Compare-SDTestResults `
    -TestName "Gateway latency" `
    -ExpectedResult ([PSCustomObject]@{
        ID = "CONNECTIVITY_GATEWAY_LATENCY"
        Status = "OK"
        Target = "Demo Ethernet"
        MessageKey = "Rules.Connectivity.Latency.Normal"
    }) `
    -ActualResult $ActualResults[1]


# Configuration propagation through analysis functions

$ConfiguredHardware = [PSCustomObject]@{
    VolumeCollectionSucceeded = $true
    UsedMemoryPercentage = 85.0
    Volumes = @(
        [PSCustomObject]@{
            VolumeLetter = "C"
            VolumeFreeSpacePercent = 25.0
        }
        [PSCustomObject]@{
            VolumeLetter = "D"
            VolumeFreeSpacePercent = 15.0
        }
    )
}

$ConfiguredStorageResults = @(Invoke-SDStorageAnalysis `
    -Hardware $ConfiguredHardware `
    -WarningThreshold 30 `
    -ErrorThreshold 20)

if (-not (Assert-SDTestResult -TestName "Configured storage result count" -ExpectedResult 2 -ActualResult $ConfiguredStorageResults.Count)) {
    throw "Invalid configured storage result count."
}

Compare-SDTestResults `
    -TestName "Configured storage threshold changes C: to Warning" `
    -ExpectedResult ([PSCustomObject]@{
        ID = "STORAGE_FREE_SPACE"
        Target = "C:"
        Status = "Warning"
        WarningThreshold = [double]30
        ErrorThreshold = [double]20
    }) `
    -ActualResult $ConfiguredStorageResults[0]

Compare-SDTestResults `
    -TestName "Configured storage threshold changes D: to Error" `
    -ExpectedResult ([PSCustomObject]@{
        ID = "STORAGE_FREE_SPACE"
        Target = "D:"
        Status = "Error"
        WarningThreshold = [double]30
        ErrorThreshold = [double]20
    }) `
    -ActualResult $ConfiguredStorageResults[1]

$ConfiguredMemoryResult = Invoke-SDMemoryAnalysis `
    -Hardware $ConfiguredHardware `
    -WarningThreshold 70 `
    -ErrorThreshold 80

Compare-SDTestResults `
    -TestName "Configured memory threshold changes status to Error" `
    -ExpectedResult ([PSCustomObject]@{
        ID = "MEMORY_USED"
        Status = "Error"
        WarningThreshold = [double]70
        ErrorThreshold = [double]80
    }) `
    -ActualResult $ConfiguredMemoryResult

$ConfiguredGateway = [PSCustomObject]@{
    InterfaceName = "Demo Ethernet"
    Gateway = "192.0.2.1"
    CollectionSucceeded = $true
    Reachable = $true
    PacketLossPercentage = 0
    AverageResponseTime = 100
}

$ConfiguredInternet = [PSCustomObject]@{
    CollectionSucceeded = $true
    Reachable = $true
    PacketLossPercentage = 0
    AverageResponseTime = 200
}

$ConfiguredResults = @(Invoke-SDConnectivityAnalysis `
    -GatewayConnectivity @($ConfiguredGateway) `
    -InternetConnectivity $ConfiguredInternet `
    -DNSConnectivity $MockDNS `
    -LatencyWarningThreshold 50 `
    -LatencyErrorThreshold 150)

$GatewayLatency = $ConfiguredResults | Where-Object { $_.ID -eq "CONNECTIVITY_GATEWAY_LATENCY" }
$InternetLatency = $ConfiguredResults | Where-Object { $_.ID -eq "CONNECTIVITY_INTERNET_LATENCY" }

Compare-SDTestResults `
    -TestName "Configured gateway latency" `
    -ExpectedResult ([PSCustomObject]@{
        Status = "Warning"
        WarningThreshold = [double]50
        ErrorThreshold = [double]150
        MessageKey = "Rules.Connectivity.Latency.High"
    }) `
    -ActualResult $GatewayLatency

Compare-SDTestResults `
    -TestName "Configured Internet latency" `
    -ExpectedResult ([PSCustomObject]@{
        Status = "Error"
        WarningThreshold = [double]50
        ErrorThreshold = [double]150
        MessageKey = "Rules.Connectivity.Latency.Critical"
    }) `
    -ActualResult $InternetLatency

# Explicit inclusive ICMP latency boundaries, zero, and invalid threshold pairs.

foreach ($Case in @(
    @{ Value = 0; Warning = 10.0; Error = 20.0; Status = "OK" }
    @{ Value = 9; Warning = 10.0; Error = 20.0; Status = "OK" }
    @{ Value = 10; Warning = 10.0; Error = 20.0; Status = "Warning" }
    @{ Value = 20; Warning = 10.0; Error = 20.0; Status = "Error" }
    @{ Value = 0; Warning = 0.0; Error = 20.0; Status = "Warning" }
)) {
    $MockResult = [PSCustomObject]@{
        CollectionSucceeded = $true
        Reachable = $true
        AverageResponseTime = $Case.Value
    }

    $Actual = Test-SDICMPLatencyRule -Result $MockResult `
        -ID "CONNECTIVITY_INTERNET_LATENCY" -Target "Internet" `
        -WarningThreshold $Case.Warning -ErrorThreshold $Case.Error

    Compare-SDTestResults `
        -TestName "Custom latency $($Case.Value) ms, thresholds $($Case.Warning)/$($Case.Error)" `
        -ExpectedResult ([PSCustomObject]@{
            Status = $Case.Status
            WarningThreshold = [double]$Case.Warning
            ErrorThreshold = [double]$Case.Error
        }) `
        -ActualResult $Actual
}

foreach ($Case in @(
    @{ Warning = -1.0; Error = 20.0 }
    @{ Warning = 20.0; Error = 20.0 }
    @{ Warning = 30.0; Error = 20.0 }
    @{ Warning = [double]::NaN; Error = 20.0 }
    @{ Warning = 10.0; Error = [double]::PositiveInfinity }
)) {
    $Actual = $false
    try {
        $null = Test-SDICMPLatencyRule -Result $ConfiguredInternet `
            -ID "CONNECTIVITY_INTERNET_LATENCY" -Target "Internet" `
            -WarningThreshold $Case.Warning -ErrorThreshold $Case.Error
    }
    catch {
        $Actual = $_.Exception.Message -eq "Invalid ICMP latency threshold configuration."
    }

    if (-not (Assert-SDTestResult `
        -TestName "Reject invalid latency thresholds $($Case.Warning)/$($Case.Error)" `
        -ExpectedResult $true -ActualResult $Actual)) {
        throw "Invalid latency threshold validation."
    }
}

# The recurrence threshold applies to the count of events within each group.

$EventInfo = [PSCustomObject]@{
    CollectionSucceeded = $true
    Events = $MockEvents
}

foreach ($Case in @(
    @{ Threshold = 5; Status = "Warning"; Count = 2 }
    @{ Threshold = 6; Status = "Warning"; Count = 1 }
    @{ Threshold = 7; Status = "OK"; Count = 0 }
)) {
    $ConfiguredEvents = @(Invoke-SDEventLogAnalysis `
        -EventLogInfo $EventInfo `
        -RecurringEventThreshold $Case.Threshold)

    $Recurring = $ConfiguredEvents | Where-Object { $_.ID -eq "EVENT_RECURRING_ERROR" }

    Compare-SDTestResults `
        -TestName "Configured recurring event threshold $($Case.Threshold)" `
        -ExpectedResult ([PSCustomObject]@{
            Status = $Case.Status
            Value = $Case.Count
            Threshold = $Case.Threshold
            Unit = "groups"
        }) `
        -ActualResult $Recurring
}

# Collection failures

$CollectionCases = @(
    @{
        Rule = "Invoke-SDStorageAnalysis"
        Parameters = @{
            Hardware = [PSCustomObject]@{
                VolumeCollectionSucceeded = $false
                Volumes = @()
            }
            WarningThreshold = 20
            ErrorThreshold = 10
        }
        ID = "STORAGE_COLLECTION"
        Target = "Stockage"
        Key = "Storage"
    }
    @{
        Rule = "Invoke-SDNetworkAnalysis"
        Parameters = @{
            Network = [PSCustomObject]@{
                AdapterCollectionSucceeded = $false
                Adapters = @()
            }
        }
        ID = "NETWORK_COLLECTION"
        Target = "Interfaces réseau"
        Key = "Network"
    }
    @{
        Rule = "Invoke-SDServiceAnalysis"
        Parameters = @{
            Services = [PSCustomObject]@{
                CollectionSucceed = $false
                Services = @()
            }
        }
        ID = "SERVICE_COLLECTION"
        Target = "Services Windows"
        Key = "Services"
    }
    @{
        Rule = "Invoke-SDEventLogAnalysis"
        Parameters = @{
            EventLogInfo = [PSCustomObject]@{
                CollectionSucceeded = $false
                Events = @()
            }
            RecurringEventThreshold = 5
        }
        ID = "EVENT_LOG_COLLECTION"
        Target = "Journaux d'événements"
        Key = "EventLogs"
    }
)

foreach ($Case in $CollectionCases) {
    $Rule = $Case.Rule
    $Parameters = $Case.Parameters
    $ActualResult = & $Rule @Parameters

    Compare-SDTestResults `
        -TestName "Collection failure: $($Case.Key)" `
        -ExpectedResult ([PSCustomObject]@{
            ID = $Case.ID
            Status = "Unknown"
            Target = $Case.Target
            TargetKey = "Rules.Collection.$($Case.Key).Target"
            Value = $null
            MessageKey = "Rules.Collection.$($Case.Key).Failed"
        }) `
        -ActualResult $ActualResult
}


Write-Host "`nRules test suite passed." -ForegroundColor Green
