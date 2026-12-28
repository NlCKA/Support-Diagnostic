$ErrorActionPreference = "Stop"
. "$PSScriptRoot\TestHelpers.ps1"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$OriginalModulePath = Join-Path $ProjectRoot 'SupportDiagnostic.psm1'

$TemporaryRoot = Join-Path `
    ([System.IO.Path]::GetTempPath()) `
    ("SD-Configuration-Tests-" + [guid]::NewGuid().ToString())

$TemporaryCLI = Join-Path $TemporaryRoot 'SupportDiagnostic.ps1'
$TemporaryModule = Join-Path $TemporaryRoot 'SupportDiagnostic.psm1'
$ConfigPath = Join-Path $TemporaryRoot 'support-diagnostic.conf'

$Results = New-Object 'System.Collections.Generic.List[bool]'

function Assert-SDConfigurationIntegration {
    param(
        [string]$Name,
        $Expected,
        $Actual
    )

    $Results.Add(
        (Assert-SDTestResult `
            -TestName $Name `
            -ExpectedResult $Expected `
            -ActualResult $Actual)
    )
}

function Set-SDIntegrationConfiguration {
    param(
        [string]$Content
    )

    Set-Content `
        -LiteralPath $ConfigPath `
        -Value $Content `
        -Encoding UTF8 `
        -ErrorAction Stop
}

function Invoke-SDIntegrationCLI {
    param(
        [hashtable]$Parameters = @{},
        [string]$Culture = 'en-US',
        [double]$MemoryUsage = 75
    )

    $global:SDConfigurationIntegrationState = @{
        Culture = $Culture
        MemoryUsage = $MemoryUsage
        DiagnosticCalls = 0
        InternetCalls = 0
        GatewayCalls = 0
        DNSCalls = 0
        ShowCalls = 0
        HtmlCalls = 0
        JsonCalls = 0
        TextCalls = 0
        InternetPingCount = $null
        GatewayPingCount = $null
        DNSDomain = $null
        InternetDestination = $null
        InternetTimeout = $null
        GatewayTimeout = $null
        EventHours = $null
        EventLogNames = $null
        EventLevels = $null
        MonitoredServices = $null
        HtmlPath = $null
        JsonPath = $null
        TextPath = $null
        Theme = $null
        Language = $null
        FallbackLanguage = $null
        ViewMode = $null
        OpenReport = $null
        Diagnostic = $null
    }

    $Arguments = $Parameters.Clone()

    $ErrorMessage = $null

    # A relative output path is resolved from the isolated temporary directory.
    # Do not inject OutputPath, since that would hide the configured value.
    Push-Location -LiteralPath $TemporaryRoot
    try {
        & $TemporaryCLI @Arguments | Out-Null
    }
    catch {
        $ErrorMessage = $_.Exception.Message
    }
    finally {
        Pop-Location
    }

    return [PSCustomObject]@{
        State = $global:SDConfigurationIntegrationState
        ErrorMessage = $ErrorMessage
    }
}

function Get-SDIntegrationAnalysisResult {
    param(
        $Diagnostic,
        [string]$Section,
        [string]$ID,
        [string]$Target
    )

    if ($null -eq $Diagnostic -or $null -eq $Diagnostic.Analysis) {
        return
    }

    $Diagnostic.Analysis.$Section |
        Where-Object {
            $_.ID -eq $ID -and
            (-not $Target -or $_.Target -eq $Target)
        } |
        Select-Object -First 1
}

try {
    New-Item `
        -ItemType Directory `
        -Path $TemporaryRoot `
        -ErrorAction Stop |
        Out-Null

    Copy-Item `
        -LiteralPath "$ProjectRoot\SupportDiagnostic.ps1" `
        -Destination $TemporaryCLI `
        -ErrorAction Stop

    foreach ($Directory in @(
        'Configuration',
        'Localization',
        'Core'
    )) {
        Copy-Item `
            -LiteralPath (Join-Path $ProjectRoot $Directory) `
            -Destination $TemporaryRoot `
            -Recurse `
            -ErrorAction Stop
    }

    # Prevent the temporary CLI from resolving commands
    # from the original module.

    Get-Module SupportDiagnostic |
        Remove-Module -Force

    # --------------------------------------------------
    # Temporary module
    # --------------------------------------------------

    $MockModule = @'
. "$PSScriptRoot\Localization\Localization.ps1"

. "$PSScriptRoot\Configuration\Parser.ps1"
. "$PSScriptRoot\Configuration\Schema.ps1"
. "$PSScriptRoot\Configuration\Validation.ps1"
. "$PSScriptRoot\Configuration\Configuration.ps1"

. "$PSScriptRoot\Core\Result.ps1"
. "$PSScriptRoot\Core\Thresholds.ps1"
. "$PSScriptRoot\Core\Summary.ps1"
. "$PSScriptRoot\Core\Rules\Hardware.ps1"
. "$PSScriptRoot\Core\Rules\Connectivity.ps1"
. "$PSScriptRoot\Core\Rules\EventLogs.ps1"
. "$PSScriptRoot\Core\Diagnostic.ps1"

# --------------------------------------------------
# Simulated Windows culture
# --------------------------------------------------

function Get-UICulture {
    [System.Globalization.CultureInfo]::GetCultureInfo(
        $global:SDConfigurationIntegrationState.Culture
    )
}

# --------------------------------------------------
# Simulated collectors
# --------------------------------------------------

function Get-SDSystemInfo {
    param($Localization)

    $global:SDConfigurationIntegrationState.DiagnosticCalls++

    return [PSCustomObject]@{
        ComputerName = 'DEMO-PC-01'
        Manufacturer = 'Demo Manufacturer'
        Model = 'Demo Workstation'
        SerialNumber = 'DEMO-SN-001'
        BiosVersion = '1.0.0'
        WindowsName = 'Windows 11 Pro'
        WindowsVersion = '10.0'
        WindowsBuild = '26100'
        Architecture = '64-bit'
        LastBootTime = [datetime]'2026-01-01T08:00:00'
        UpTime = [timespan]::FromHours(4)
    }
}

function Get-SDHardwareInfo {
    param($Localization)

    $Usage = [double]$global:SDConfigurationIntegrationState.MemoryUsage

    $TotalMemory = 32.0
    $UsedMemory = $TotalMemory * ($Usage / 100)

    return [PSCustomObject]@{
        ProcessorCollectionSucceeded = $true
        MemoryCollectionSucceeded = $true
        VolumeCollectionSucceeded = $true
        ProcessorName = 'Demo Processor'
        CoresCount = 8
        ThreadCount = 16
        TotalMemory = $TotalMemory
        AvailableMemory = $TotalMemory - $UsedMemory
        UsedMemory = $UsedMemory
        UsedMemoryPercentage = $Usage
        Volumes = @(
            [PSCustomObject]@{
                VolumeLetter = 'C'
                VolumeTotalSize = 100.0
                VolumeRemainingSize = 25.0
                VolumeUsedSpace = 75.0
                VolumeFreeSpacePercent = 25.0
            }
            [PSCustomObject]@{
                VolumeLetter = 'D'
                VolumeTotalSize = 100.0
                VolumeRemainingSize = 15.0
                VolumeUsedSpace = 85.0
                VolumeFreeSpacePercent = 15.0
            }
        )
    }
}

function Get-SDNetworkInfo {
    param($Localization)

    return [PSCustomObject]@{
        AdapterCollectionSucceeded = $true
        RouteCollectionSucceeded = $true
        Adapters = @()
    }
}

function Get-SDServiceInfo {
    [CmdletBinding()]
    param(
        $Localization,
        [string[]]$MonitoredServices
    )

    $global:SDConfigurationIntegrationState.MonitoredServices = $MonitoredServices

    return [PSCustomObject]@{
        CollectionSucceed = $true
        Services = @(
            foreach ($ServiceName in $MonitoredServices) {
                [PSCustomObject]@{
                    ServiceName = $ServiceName
                    ServiceExists = $true
                    ServiceDisplayName = $ServiceName
                    ServiceState = 'Running'
                    ServiceStatus = 'OK'
                    ServiceStartMode = 'Auto'
                    ServiceProcessId = 1234
                    ServiceExitCode = 0
                }
            }
        )
    }
}

function Get-SDEventLogInfo {
    [CmdletBinding()]
    param(
        $Localization,
        [int]$Hours,
        [string[]]$LogNames,
        [int[]]$Levels
    )

    $global:SDConfigurationIntegrationState.EventHours = $Hours
    $global:SDConfigurationIntegrationState.EventLogNames = $LogNames
    $global:SDConfigurationIntegrationState.EventLevels = $Levels

    # Fixed fictitious records: two groups with five and six occurrences.
    # The mock captures collector inputs; the real recurrence rule analyzes them.
    $Events = @(
        1..5 | ForEach-Object {
            [PSCustomObject]@{
                EventID = 100
                EventProvider = 'Demo Provider'
                EventLogName = 'Application'
                EventLevel = 2
            }
        }
        1..6 | ForEach-Object {
            [PSCustomObject]@{
                EventID = 101
                EventProvider = 'Demo Provider'
                EventLogName = 'Application'
                EventLevel = 2
            }
        }
    )

    return [PSCustomObject]@{
        CollectionSucceeded = $true
        Hours = $Hours
        LogNames = $LogNames
        Levels = $Levels
        StartTime = ([datetime]'2026-01-01T12:00:00').AddHours(-$Hours)
        Events = $Events
    }
}

function Get-SDInternetConnectivity {
    [CmdletBinding()]
    param(
        [string]$Destination,
        [int]$PacketsSent,
        [int]$Timeout
    )

    $global:SDConfigurationIntegrationState.InternetCalls++
    $global:SDConfigurationIntegrationState.InternetPingCount = $PacketsSent
    $global:SDConfigurationIntegrationState.InternetDestination = $Destination
    $global:SDConfigurationIntegrationState.InternetTimeout = $Timeout

    return [PSCustomObject]@{
        Destination = $Destination
        CollectionSucceeded = $true
        PacketsSent = $PacketsSent
        PacketsReceived = $PacketsSent
        AverageResponseTime = 200.0
        PacketLossPercentage = 0.0
        Reachable = $true
        ErrorMessage = $null
    }
}

function Get-SDGatewayConnectivity {
    [CmdletBinding()]
    param(
        $NetworkInfo,
        [int]$PacketsSent,
        [int]$Timeout
    )

    $global:SDConfigurationIntegrationState.GatewayCalls++
    $global:SDConfigurationIntegrationState.GatewayPingCount = $PacketsSent
    $global:SDConfigurationIntegrationState.GatewayTimeout = $Timeout

    return [PSCustomObject]@{
        InterfaceName = 'Demo Ethernet'
        Gateway = '192.0.2.1'
        CollectionSucceeded = $true
        PacketsSent = $PacketsSent
        PacketsReceived = $PacketsSent
        AverageResponseTime = 75.0
        PacketLossPercentage = 0.0
        Reachable = $true
        ErrorMessage = $null
    }
}

function Get-SDDNSConnectivity {
    param(
        [string]$DomainName = 'example.com'
    )

    $global:SDConfigurationIntegrationState.DNSCalls++
    $global:SDConfigurationIntegrationState.DNSDomain = $DomainName

    return [PSCustomObject]@{
        DomainName = $DomainName
        ResolutionSucceeded = $true
        ResolvedAddresses = @('203.0.113.10')
        ResolutionTime = 15.0
        ErrorMessage = $null
    }
}

# --------------------------------------------------
# Simulated unrelated analysis functions
#
# Invoke-SDDiagnostic, memory/storage/latency/event analysis
# and their rules remain real production functions.
# --------------------------------------------------

function Invoke-SDNetworkAnalysis {
    param($Network)
}

function Invoke-SDServiceAnalysis {
    param($Services)
}

# --------------------------------------------------
# Simulated presentation and exports
# --------------------------------------------------

function Show-SDDiagnostic {
    param(
        $Diagnostic,
        $ViewMode,
        $Localization
    )

    $global:SDConfigurationIntegrationState.ShowCalls++
    $global:SDConfigurationIntegrationState.Diagnostic = $Diagnostic
    $global:SDConfigurationIntegrationState.ViewMode = $ViewMode
    $global:SDConfigurationIntegrationState.Language = $Localization.Language
    $global:SDConfigurationIntegrationState.FallbackLanguage = $Localization.FallbackLanguage
}

function Export-SDHtmlReport {
    [CmdletBinding()]
    param(
        $Diagnostic,
        $Path,
        $Localization,
        [switch]$Open,
        [ValidateSet('Auto', 'Light', 'Dark')]
        [string]$Theme = 'Auto'
    )

    $global:SDConfigurationIntegrationState.HtmlCalls++
    $global:SDConfigurationIntegrationState.OpenReport = $Open.IsPresent
    $global:SDConfigurationIntegrationState.HtmlPath = $Path
    $global:SDConfigurationIntegrationState.Theme = $Theme
}

function Export-SDJsonReport {
    [CmdletBinding()]
    param(
        $Diagnostic,
        $Path,
        $Localization
    )

    $global:SDConfigurationIntegrationState.JsonCalls++
    $global:SDConfigurationIntegrationState.JsonPath = $Path
}

function Export-SDTextReport {
    [CmdletBinding()]
    param(
        $Diagnostic,
        $Path,
        $Localization
    )

    $global:SDConfigurationIntegrationState.TextCalls++
    $global:SDConfigurationIntegrationState.TextPath = $Path
}

Export-ModuleMember -Function @(
    'Get-SDConfiguration'
    'Get-SDAvailableLanguages'
    'Get-SDLocalization'
    'Get-SDLocalizedString'
    'Resolve-SDLanguage'
    'Invoke-SDDiagnostic'
    'Show-SDDiagnostic'
    'Export-SDHtmlReport'
    'Export-SDJsonReport'
    'Export-SDTextReport'
)
'@

    Set-Content `
        -LiteralPath $TemporaryModule `
        -Value $MockModule `
        -Encoding UTF8 `
        -ErrorAction Stop

    # --------------------------------------------------
    # Scenario 1 - Default configuration
    # --------------------------------------------------

    Write-Host "`n[TEST] Default configuration" -ForegroundColor Cyan

    $Run = Invoke-SDIntegrationCLI `
        -Culture 'fr-FR' `
        -MemoryUsage 90

    $State = $Run.State

    Assert-SDConfigurationIntegration 'Default - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'Default - Diagnostic calls' 1 $State.DiagnosticCalls
    Assert-SDConfigurationIntegration 'Default - Presentation calls' 1 $State.ShowCalls
    Assert-SDConfigurationIntegration 'Default - Language' 'fr-FR' $State.Language
    Assert-SDConfigurationIntegration 'Default - Fallback language' 'en-US' $State.FallbackLanguage
    Assert-SDConfigurationIntegration 'Default - View mode' 'Detailed' $State.ViewMode
    Assert-SDConfigurationIntegration 'Default - DNS domain' 'example.com' $State.DNSDomain
    Assert-SDConfigurationIntegration 'Default - Internet ping count' 2 $State.InternetPingCount
    Assert-SDConfigurationIntegration 'Default - Gateway ping count' 2 $State.GatewayPingCount
    Assert-SDConfigurationIntegration 'Default - Memory status at 90%' 'Warning' (Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Memory -ID "MEMORY_USED").Status
    Assert-SDConfigurationIntegration 'Default - HTML exports' 0 $State.HtmlCalls
    Assert-SDConfigurationIntegration 'Default - JSON exports' 0 $State.JsonCalls
    Assert-SDConfigurationIntegration 'Default - Text exports' 0 $State.TextCalls
    Assert-SDConfigurationIntegration 'Default - Internet destination' '1.1.1.1' $State.InternetDestination
    Assert-SDConfigurationIntegration 'Default - Internet timeout' 1000 $State.InternetTimeout
    Assert-SDConfigurationIntegration 'Default - Gateway timeout' 1000 $State.GatewayTimeout
    Assert-SDConfigurationIntegration 'Default - Event hours' 24 $State.EventHours
    Assert-SDConfigurationIntegration 'Default - Log names' 'System,Application' ($State.EventLogNames -join ',')
    Assert-SDConfigurationIntegration 'Default - Event levels' '1,2' ($State.EventLevels -join ',')
    Assert-SDConfigurationIntegration 'Default - Monitored services' 'Dhcp,Dnscache,Spooler,EventLog,wuauserv,WlanSvc,Winmgmt,BITS' ($State.MonitoredServices -join ',')

    $DefaultStorage = Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Storage -ID 'STORAGE_FREE_SPACE' -Target 'C:'
    $DefaultLatency = Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Connectivity -ID 'CONNECTIVITY_INTERNET_LATENCY'
    $DefaultRecurring = Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Event -ID 'EVENT_RECURRING_ERROR'

    Assert-SDConfigurationIntegration 'Default - Storage warning threshold' ([double]20) $DefaultStorage.WarningThreshold
    Assert-SDConfigurationIntegration 'Default - Storage error threshold' ([double]10) $DefaultStorage.ErrorThreshold
    Assert-SDConfigurationIntegration 'Default - Storage C status' 'OK' $DefaultStorage.Status
    Assert-SDConfigurationIntegration 'Default - Latency warning threshold' ([double]150) $DefaultLatency.WarningThreshold
    Assert-SDConfigurationIntegration 'Default - Latency error threshold' ([double]500) $DefaultLatency.ErrorThreshold
    Assert-SDConfigurationIntegration 'Default - Internet latency status' 'Warning' $DefaultLatency.Status
    Assert-SDConfigurationIntegration 'Default - Recurrence threshold' 5 $DefaultRecurring.Threshold
    Assert-SDConfigurationIntegration 'Default - Recurring groups' 2 $DefaultRecurring.Value

    # --------------------------------------------------
    # Scenario 2 - Custom configuration
    # --------------------------------------------------

    Write-Host "`n[TEST] Custom configuration" -ForegroundColor Cyan

    $CustomConfiguration = @"
[General]
Language = en-US

[Memory]
WarningThreshold = 60
ErrorThreshold = 85

[Storage]
WarningThreshold = 30
ErrorThreshold = 20

[Network]
InternetDestination = 198.51.100.10
DNSDomain = example.org
PingCount = 5
PingTimeout = 2400
LatencyWarningThreshold = 50
LatencyErrorThreshold = 150

[EventLogs]
Hours = 48
LogNames = Application
Levels = 2, 3
RecurringEventThreshold = 6

[Services]
MonitoredServices = Spooler, BITS

[Reporting]
ViewMode = Summary
OpenReport = true
Theme = Dark
"@

    Set-SDIntegrationConfiguration $CustomConfiguration

    $Run = Invoke-SDIntegrationCLI `
        -Culture 'fr-FR' `
        -MemoryUsage 70 `
        -Parameters @{
            OutputFormat = @('Html', 'Json', 'Txt')
        }

    $State = $Run.State

    Assert-SDConfigurationIntegration 'Custom - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'Custom - Diagnostic calls' 1 $State.DiagnosticCalls
    Assert-SDConfigurationIntegration 'Custom - Configured language' 'en-US' $State.Language
    Assert-SDConfigurationIntegration 'Custom - View mode' 'Summary' $State.ViewMode
    Assert-SDConfigurationIntegration 'Custom - DNS domain' 'example.org' $State.DNSDomain
    Assert-SDConfigurationIntegration 'Custom - Internet ping count' 5 $State.InternetPingCount
    Assert-SDConfigurationIntegration 'Custom - Gateway ping count' 5 $State.GatewayPingCount
    Assert-SDConfigurationIntegration 'Custom - Internet collector calls' 1 $State.InternetCalls
    Assert-SDConfigurationIntegration 'Custom - Gateway collector calls' 1 $State.GatewayCalls
    Assert-SDConfigurationIntegration 'Custom - DNS collector calls' 1 $State.DNSCalls
    Assert-SDConfigurationIntegration 'Custom - Memory status at 70%' 'Warning' (Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Memory -ID "MEMORY_USED").Status
    Assert-SDConfigurationIntegration 'Custom - HTML exports' 1 $State.HtmlCalls
    Assert-SDConfigurationIntegration 'Custom - JSON exports' 1 $State.JsonCalls
    Assert-SDConfigurationIntegration 'Custom - Text exports' 1 $State.TextCalls
    Assert-SDConfigurationIntegration 'Custom - Open HTML report' $true $State.OpenReport
    Assert-SDConfigurationIntegration 'Custom - Internet destination' '198.51.100.10' $State.InternetDestination
    Assert-SDConfigurationIntegration 'Custom - Internet timeout' 2400 $State.InternetTimeout
    Assert-SDConfigurationIntegration 'Custom - Gateway timeout' 2400 $State.GatewayTimeout
    Assert-SDConfigurationIntegration 'Custom - Event hours' 48 $State.EventHours
    Assert-SDConfigurationIntegration 'Custom - Log names' 'Application' ($State.EventLogNames -join ',')
    Assert-SDConfigurationIntegration 'Custom - Event levels' '2,3' ($State.EventLevels -join ',')
    Assert-SDConfigurationIntegration 'Custom - Monitored services' 'Spooler,BITS' ($State.MonitoredServices -join ',')
    Assert-SDConfigurationIntegration 'Custom - HTML theme' 'Dark' $State.Theme

    $CustomStorageC = Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Storage -ID 'STORAGE_FREE_SPACE' -Target 'C:'
    $CustomStorageD = Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Storage -ID 'STORAGE_FREE_SPACE' -Target 'D:'
    $CustomGatewayLatency = Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Connectivity -ID 'CONNECTIVITY_GATEWAY_LATENCY'
    $CustomInternetLatency = Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Connectivity -ID 'CONNECTIVITY_INTERNET_LATENCY'
    $CustomRecurring = Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Event -ID 'EVENT_RECURRING_ERROR'

    Assert-SDConfigurationIntegration 'Custom - Storage warning threshold' ([double]30) $CustomStorageC.WarningThreshold
    Assert-SDConfigurationIntegration 'Custom - Storage error threshold' ([double]20) $CustomStorageC.ErrorThreshold
    Assert-SDConfigurationIntegration 'Custom - Storage C status' 'Warning' $CustomStorageC.Status
    Assert-SDConfigurationIntegration 'Custom - Storage D status' 'Error' $CustomStorageD.Status
    Assert-SDConfigurationIntegration 'Custom - Gateway latency warning threshold' ([double]50) $CustomGatewayLatency.WarningThreshold
    Assert-SDConfigurationIntegration 'Custom - Gateway latency error threshold' ([double]150) $CustomGatewayLatency.ErrorThreshold
    Assert-SDConfigurationIntegration 'Custom - Gateway latency status' 'Warning' $CustomGatewayLatency.Status
    Assert-SDConfigurationIntegration 'Custom - Internet latency warning threshold' ([double]50) $CustomInternetLatency.WarningThreshold
    Assert-SDConfigurationIntegration 'Custom - Internet latency error threshold' ([double]150) $CustomInternetLatency.ErrorThreshold
    Assert-SDConfigurationIntegration 'Custom - Internet latency status' 'Error' $CustomInternetLatency.Status
    Assert-SDConfigurationIntegration 'Custom - Recurrence threshold' 6 $CustomRecurring.Threshold
    Assert-SDConfigurationIntegration 'Custom - Recurring groups' 1 $CustomRecurring.Value

    # --------------------------------------------------
    # Scenario 3 - Memory threshold boundaries
    # --------------------------------------------------

    Write-Host "`n[TEST] Memory threshold boundaries" -ForegroundColor Cyan

    $MemoryCases = @(
        @{ Usage = 0.0; Expected = 'OK' }
        @{ Usage = 59.9; Expected = 'OK' }
        @{ Usage = 60.0; Expected = 'Warning' }
        @{ Usage = 60.1; Expected = 'Warning' }
        @{ Usage = 84.9; Expected = 'Warning' }
        @{ Usage = 85.0; Expected = 'Error' }
        @{ Usage = 85.1; Expected = 'Error' }
        @{ Usage = 100.0; Expected = 'Error' }
    )

    foreach ($Case in $MemoryCases) {
        $Run = Invoke-SDIntegrationCLI -MemoryUsage $Case.Usage

        Assert-SDConfigurationIntegration `
            "Memory $($Case.Usage)% - No error" `
            $null `
            $Run.ErrorMessage

        Assert-SDConfigurationIntegration `
            "Memory $($Case.Usage)% - Status" `
            $Case.Expected `
            (Get-SDIntegrationAnalysisResult -Diagnostic $Run.State.Diagnostic -Section Memory -ID "MEMORY_USED").Status
    }

    # --------------------------------------------------
    # Scenario 4 - CLI precedence
    # --------------------------------------------------

    Write-Host "`n[TEST] CLI precedence" -ForegroundColor Cyan

    $Run = Invoke-SDIntegrationCLI `
        -Culture 'en-US' `
        -Parameters @{
            Language = 'fr-FR'
            ViewMode = 'Detailed'
            OutputFormat = @('Html')
            OpenReport = $false
        }

    $State = $Run.State

    Assert-SDConfigurationIntegration 'CLI precedence - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'CLI precedence - Language' 'fr-FR' $State.Language
    Assert-SDConfigurationIntegration 'CLI precedence - View mode' 'Detailed' $State.ViewMode
    Assert-SDConfigurationIntegration 'CLI precedence - Explicit false' $false $State.OpenReport
    Assert-SDConfigurationIntegration 'CLI precedence - HTML export' 1 $State.HtmlCalls
    Assert-SDConfigurationIntegration 'CLI precedence - DNS preserved' 'example.org' $State.DNSDomain
    Assert-SDConfigurationIntegration 'CLI precedence - Ping count preserved' 5 $State.InternetPingCount

    # --------------------------------------------------
    # Scenario 5 - Explicit automatic language
    # --------------------------------------------------

    Write-Host "`n[TEST] Explicit automatic language" -ForegroundColor Cyan

    $AutomaticCases = @(
        @{ Culture = 'fr-FR'; Expected = 'fr-FR' }
        @{ Culture = 'fr-CA'; Expected = 'fr-FR' }
        @{ Culture = 'en-US'; Expected = 'en-US' }
        @{ Culture = 'en-GB'; Expected = 'en-US' }
        @{ Culture = 'de-DE'; Expected = 'en-US' }
    )

    foreach ($Case in $AutomaticCases) {
        $Run = Invoke-SDIntegrationCLI `
            -Culture $Case.Culture `
            -Parameters @{
                Language = 'Auto'
            }

        Assert-SDConfigurationIntegration `
            "Explicit Auto $($Case.Culture) - No error" `
            $null `
            $Run.ErrorMessage

        Assert-SDConfigurationIntegration `
            "Explicit Auto $($Case.Culture) - Language" `
            $Case.Expected `
            $Run.State.Language
    }

    # --------------------------------------------------
    # Scenario 6 - Conditional report opening
    # --------------------------------------------------

    Write-Host "`n[TEST] Conditional report opening" -ForegroundColor Cyan

    # Configuration enables OpenReport, but no export
    # has been requested.

    $Run = Invoke-SDIntegrationCLI

    Assert-SDConfigurationIntegration 'No export - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'No export - Diagnostic calls' 1 $Run.State.DiagnosticCalls
    Assert-SDConfigurationIntegration 'No export - HTML exports' 0 $Run.State.HtmlCalls

    # JSON and TXT do not require HTML.

    $Run = Invoke-SDIntegrationCLI -Parameters @{
        OutputFormat = @('Json', 'Txt')
    }

    Assert-SDConfigurationIntegration 'Non-HTML export - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'Non-HTML export - HTML exports' 0 $Run.State.HtmlCalls
    Assert-SDConfigurationIntegration 'Non-HTML export - JSON exports' 1 $Run.State.JsonCalls
    Assert-SDConfigurationIntegration 'Non-HTML export - Text exports' 1 $Run.State.TextCalls

    # HTML inherits the configured value.

    $Run = Invoke-SDIntegrationCLI -Parameters @{
        OutputFormat = @('Html')
    }

    Assert-SDConfigurationIntegration 'HTML export - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'HTML export - Configured opening' $true $Run.State.OpenReport

    # Explicit OpenReport without HTML remains invalid.

    $Run = Invoke-SDIntegrationCLI -Parameters @{
        OpenReport = $true
    }

    Assert-SDConfigurationIntegration `
        'Explicit opening without HTML - Error' `
        'The -OpenReport parameter requires the Html export format.' `
        $Run.ErrorMessage

    Assert-SDConfigurationIntegration `
        'Explicit opening without HTML - Diagnostic prevented' `
        0 `
        $Run.State.DiagnosticCalls

    # Explicit OpenReport with JSON only is also invalid.

    $Run = Invoke-SDIntegrationCLI -Parameters @{
        OutputFormat = @('Json')
        OpenReport = $true
    }

    Assert-SDConfigurationIntegration `
        'Explicit opening with JSON - Error' `
        'The -OpenReport parameter requires the Html export format.' `
        $Run.ErrorMessage

    Assert-SDConfigurationIntegration `
        'Explicit opening with JSON - Diagnostic prevented' `
        0 `
        $Run.State.DiagnosticCalls

    Assert-SDConfigurationIntegration `
        'Explicit opening with JSON - Export prevented' `
        0 `
        $Run.State.JsonCalls

    # --------------------------------------------------
    # Scenario 7 - Partial configuration
    # --------------------------------------------------

    Write-Host "`n[TEST] Partial configuration" -ForegroundColor Cyan

    Set-SDIntegrationConfiguration @"
[Network]
PingCount = 7
"@

    $Run = Invoke-SDIntegrationCLI `
        -Culture 'fr-CA' `
        -MemoryUsage 92 `
        -Parameters @{
            OutputFormat = @('Html')
        }

    $State = $Run.State

    Assert-SDConfigurationIntegration 'Partial - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'Partial - Automatic language' 'fr-FR' $State.Language
    Assert-SDConfigurationIntegration 'Partial - Default view mode' 'Detailed' $State.ViewMode
    Assert-SDConfigurationIntegration 'Partial - Default DNS domain' 'example.com' $State.DNSDomain
    Assert-SDConfigurationIntegration 'Partial - Internet ping count' 7 $State.InternetPingCount
    Assert-SDConfigurationIntegration 'Partial - Gateway ping count' 7 $State.GatewayPingCount
    Assert-SDConfigurationIntegration 'Partial - Default memory thresholds' 'Warning' (Get-SDIntegrationAnalysisResult -Diagnostic $State.Diagnostic -Section Memory -ID "MEMORY_USED").Status
    Assert-SDConfigurationIntegration 'Partial - Default report opening' $false $State.OpenReport
    Assert-SDConfigurationIntegration 'Partial - Default theme' 'Auto' $State.Theme
    Assert-SDConfigurationIntegration 'Partial - Default ping timeout' 1000 $State.InternetTimeout
    Assert-SDConfigurationIntegration 'Partial - Default event hours' 24 $State.EventHours

    # Explicit true overrides the default false value.

    $Run = Invoke-SDIntegrationCLI -Parameters @{
        OutputFormat = @('Html')
        OpenReport = $true
    }

    Assert-SDConfigurationIntegration 'Explicit true - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'Explicit true - Report opening' $true $Run.State.OpenReport

    # --------------------------------------------------
    # Scenario 8 - Configured automatic language
    # --------------------------------------------------

    Write-Host "`n[TEST] Configured automatic language" -ForegroundColor Cyan

    Set-SDIntegrationConfiguration @"
[General]
Language = Auto
"@

    foreach ($Case in $AutomaticCases) {
        $Run = Invoke-SDIntegrationCLI -Culture $Case.Culture

        Assert-SDConfigurationIntegration `
            "Configured Auto $($Case.Culture) - No error" `
            $null `
            $Run.ErrorMessage

        Assert-SDConfigurationIntegration `
            "Configured Auto $($Case.Culture) - Language" `
            $Case.Expected `
            $Run.State.Language
    }

    # --------------------------------------------------
    # Scenario 9 - Configured explicit language
    # --------------------------------------------------

    Write-Host "`n[TEST] Configured explicit language" -ForegroundColor Cyan

    foreach ($Language in @('fr-FR', 'en-US')) {
        Set-SDIntegrationConfiguration @"
[General]
Language = $Language
"@

        $Run = Invoke-SDIntegrationCLI -Culture 'de-DE'

        Assert-SDConfigurationIntegration `
            "Configured $Language - No error" `
            $null `
            $Run.ErrorMessage

        Assert-SDConfigurationIntegration `
            "Configured $Language - Language" `
            $Language `
            $Run.State.Language
    }

    # --------------------------------------------------
    # Scenario 10 - Invalid configuration
    # --------------------------------------------------

    Write-Host "`n[TEST] Invalid configuration" -ForegroundColor Cyan

    $InvalidCases = @(
        @{
            Name = 'Unsupported language'
            Content = "[General]`nLanguage = invalid-language"
        }
        @{
            Name = 'Warning threshold below minimum'
            Content = "[Memory]`nWarningThreshold = -1"
        }
        @{
            Name = 'Error threshold above maximum'
            Content = "[Memory]`nErrorThreshold = 101"
        }
        @{
            Name = 'Equal memory thresholds'
            Content = "[Memory]`nWarningThreshold = 95`nErrorThreshold = 95"
        }
        @{
            Name = 'Reversed memory thresholds'
            Content = "[Memory]`nWarningThreshold = 95`nErrorThreshold = 80"
        }
        @{
            Name = 'Ping count below minimum'
            Content = "[Network]`nPingCount = 0"
        }
        @{
            Name = 'Ping count above maximum'
            Content = "[Network]`nPingCount = 11"
        }
        @{
            Name = 'Reversed storage thresholds'
            Content = "[Storage]`nWarningThreshold = 5`nErrorThreshold = 10"
        }
        @{
            Name = 'Equal latency thresholds'
            Content = "[Network]`nLatencyWarningThreshold = 500`nLatencyErrorThreshold = 500"
        }
        @{
            Name = 'Invalid ping timeout'
            Content = "[Network]`nPingTimeout = 99"
        }
        @{
            Name = 'Invalid event hours'
            Content = "[EventLogs]`nHours = 169"
        }
        @{
            Name = 'Invalid event level'
            Content = "[EventLogs]`nLevels = 1, 6"
        }
        @{
            Name = 'Empty monitored services'
            Content = "[Services]`nMonitoredServices ="
        }
        @{
            Name = 'Invalid recurrence threshold'
            Content = "[EventLogs]`nRecurringEventThreshold = 1"
        }
        @{
            Name = 'Invalid report theme'
            Content = "[Reporting]`nTheme = Invalid"
        }
        @{
            Name = 'Invalid output format list'
            Content = "[Reporting]`nOutputFormats = Html, Invalid"
        }
        @{
            Name = 'Invalid view mode'
            Content = "[Reporting]`nViewMode = Invalid"
        }
        @{
            Name = 'Invalid boolean'
            Content = "[Reporting]`nOpenReport = Invalid"
        }
        @{
            Name = 'Unknown section'
            Content = "[Unknown]`nValue = Test"
        }
        @{
            Name = 'Unknown parameter'
            Content = "[General]`nUnknownParameter = Test"
        }
    )

    foreach ($Case in $InvalidCases) {
        Set-SDIntegrationConfiguration $Case.Content

        $Run = Invoke-SDIntegrationCLI -Parameters @{
            OutputFormat = @('Html')
        }

        Assert-SDConfigurationIntegration `
            "$($Case.Name) - Configuration rejected" `
            $true `
            (-not [string]::IsNullOrWhiteSpace($Run.ErrorMessage))

        Assert-SDConfigurationIntegration `
            "$($Case.Name) - Diagnostic prevented" `
            0 `
            $Run.State.DiagnosticCalls

        Assert-SDConfigurationIntegration `
            "$($Case.Name) - Presentation prevented" `
            0 `
            $Run.State.ShowCalls

        Assert-SDConfigurationIntegration `
            "$($Case.Name) - Export prevented" `
            0 `
            $Run.State.HtmlCalls
    }

    # --------------------------------------------------
    # Scenario 11 - Invalid CLI language
    # --------------------------------------------------

    Write-Host "`n[TEST] Invalid CLI language" -ForegroundColor Cyan

    Set-SDIntegrationConfiguration @"
[General]
Language = en-US
"@

    foreach ($InvalidLanguage in @('invalid-language', '', ' ')) {
        $Run = Invoke-SDIntegrationCLI -Parameters @{
            Language = $InvalidLanguage
        }

        Assert-SDConfigurationIntegration `
            "Invalid CLI language '$InvalidLanguage' - Rejected" `
            $true `
            ($Run.ErrorMessage -like 'Unsupported language:*')

        Assert-SDConfigurationIntegration `
            "Invalid CLI language '$InvalidLanguage' - Diagnostic prevented" `
            0 `
            $Run.State.DiagnosticCalls
    }

    # --------------------------------------------------
    # Scenario 12 - Direct module invocation
    # --------------------------------------------------

    Write-Host "`n[TEST] Direct module invocation" -ForegroundColor Cyan

    Set-SDIntegrationConfiguration $CustomConfiguration

    $global:SDConfigurationIntegrationState.MemoryUsage = 85.0
    $global:SDConfigurationIntegrationState.DiagnosticCalls = 0

    Import-Module $TemporaryModule -Force -ErrorAction Stop

    $Localization = Get-SDLocalization `
        -Language 'en-US' `
        -FallbackLanguage 'en-US'

    # No Configuration parameter:
    # Invoke-SDDiagnostic must load it automatically.

    $Diagnostic = Invoke-SDDiagnostic -Localization $Localization

    Assert-SDConfigurationIntegration `
        'Direct module - Diagnostic calls' `
        1 `
        $global:SDConfigurationIntegrationState.DiagnosticCalls

    Assert-SDConfigurationIntegration `
        'Direct module - Memory status' `
        'Error' `
        (Get-SDIntegrationAnalysisResult -Diagnostic $Diagnostic -Section Memory -ID "MEMORY_USED").Status

    Assert-SDConfigurationIntegration `
        'Direct module - DNS domain' `
        'example.org' `
        $global:SDConfigurationIntegrationState.DNSDomain

    Assert-SDConfigurationIntegration `
        'Direct module - Internet ping count' `
        5 `
        $global:SDConfigurationIntegrationState.InternetPingCount

    Assert-SDConfigurationIntegration `
        'Direct module - Gateway ping count' `
        5 `
        $global:SDConfigurationIntegrationState.GatewayPingCount

    # Explicit configuration must override the file.

    $ExplicitConfiguration = @{
        General = @{
            Language = 'en-US'
        }
        Memory = @{
            WarningThreshold = 90.0
            ErrorThreshold = 99.0
        }
        Storage = @{
            WarningThreshold = 40.0
            ErrorThreshold = 30.0
        }
        Network = @{
            InternetDestination = '203.0.113.10'
            DNSDomain = 'example.net'
            PingCount = 3
            PingTimeout = 3200
            LatencyWarningThreshold = 250.0
            LatencyErrorThreshold = 400.0
        }
        EventLogs = @{
            Hours = 12
            LogNames = [string[]]@('System')
            Levels = [int[]]@(1)
            RecurringEventThreshold = 7
        }
        Services = @{
            MonitoredServices = [string[]]@('BITS')
        }
        Reporting = @{
            ViewMode = 'Detailed'
            OpenReport = $false
            OutputPath = '.'
            OutputFormats = [string[]]@()
            Theme = 'Light'
        }
    }

    $Diagnostic = Invoke-SDDiagnostic `
        -Localization $Localization `
        -Configuration $ExplicitConfiguration

    Assert-SDConfigurationIntegration `
        'Direct module override - Memory status' `
        'OK' `
        (Get-SDIntegrationAnalysisResult -Diagnostic $Diagnostic -Section Memory -ID "MEMORY_USED").Status

    Assert-SDConfigurationIntegration `
        'Direct module override - DNS domain' `
        'example.net' `
        $global:SDConfigurationIntegrationState.DNSDomain

    Assert-SDConfigurationIntegration `
        'Direct module override - Internet ping count' `
        3 `
        $global:SDConfigurationIntegrationState.InternetPingCount

    Assert-SDConfigurationIntegration `
        'Direct module override - Gateway ping count' `
        3 `
        $global:SDConfigurationIntegrationState.GatewayPingCount

    $ExplicitState = $global:SDConfigurationIntegrationState
    Assert-SDConfigurationIntegration 'Direct module override - Internet destination' '203.0.113.10' $ExplicitState.InternetDestination
    Assert-SDConfigurationIntegration 'Direct module override - Internet timeout' 3200 $ExplicitState.InternetTimeout
    Assert-SDConfigurationIntegration 'Direct module override - Gateway timeout' 3200 $ExplicitState.GatewayTimeout
    Assert-SDConfigurationIntegration 'Direct module override - Event hours' 12 $ExplicitState.EventHours
    Assert-SDConfigurationIntegration 'Direct module override - Log names' 'System' ($ExplicitState.EventLogNames -join ',')
    Assert-SDConfigurationIntegration 'Direct module override - Event levels' '1' ($ExplicitState.EventLevels -join ',')
    Assert-SDConfigurationIntegration 'Direct module override - Monitored services' 'BITS' ($ExplicitState.MonitoredServices -join ',')

    $ExplicitStorage = Get-SDIntegrationAnalysisResult -Diagnostic $Diagnostic -Section Storage -ID 'STORAGE_FREE_SPACE' -Target 'C:'
    $ExplicitLatency = Get-SDIntegrationAnalysisResult -Diagnostic $Diagnostic -Section Connectivity -ID 'CONNECTIVITY_INTERNET_LATENCY'
    $ExplicitRecurring = Get-SDIntegrationAnalysisResult -Diagnostic $Diagnostic -Section Event -ID 'EVENT_RECURRING_ERROR'

    Assert-SDConfigurationIntegration 'Direct module override - Storage status' 'Error' $ExplicitStorage.Status
    Assert-SDConfigurationIntegration 'Direct module override - Latency status' 'OK' $ExplicitLatency.Status
    Assert-SDConfigurationIntegration 'Direct module override - Recurrence threshold' 7 $ExplicitRecurring.Threshold
    Assert-SDConfigurationIntegration 'Direct module override - Recurrence status' 'OK' $ExplicitRecurring.Status

    # --------------------------------------------------
    # Scenario 13 - Configured output formats, path and theme
    # --------------------------------------------------

    Write-Host "`n[TEST] Configured reporting" -ForegroundColor Cyan

    $ConfiguredOutputPath = Join-Path $TemporaryRoot 'configured reports'
    $ExplicitOutputPath = Join-Path $TemporaryRoot 'explicit reports'

    Set-SDIntegrationConfiguration @"
[General]
Language = en-US

[Reporting]
OutputFormats = Html, Json
OutputPath = $ConfiguredOutputPath
OpenReport = true
Theme = Light
"@

    $Run = Invoke-SDIntegrationCLI
    $State = $Run.State

    Assert-SDConfigurationIntegration 'Configured exports - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'Configured exports - HTML export' 1 $State.HtmlCalls
    Assert-SDConfigurationIntegration 'Configured exports - JSON export' 1 $State.JsonCalls
    Assert-SDConfigurationIntegration 'Configured exports - No text export' 0 $State.TextCalls
    Assert-SDConfigurationIntegration 'Configured exports - HTML opening' $true $State.OpenReport
    Assert-SDConfigurationIntegration 'Configured exports - Light theme' 'Light' $State.Theme
    Assert-SDConfigurationIntegration 'Configured exports - Directory created' $true (Test-Path -LiteralPath $ConfiguredOutputPath -PathType Container)
    Assert-SDConfigurationIntegration 'Configured exports - HTML output directory' $ConfiguredOutputPath $(if ($State.HtmlPath) { Split-Path -Parent $State.HtmlPath })
    Assert-SDConfigurationIntegration 'Configured exports - JSON output directory' $ConfiguredOutputPath $(if ($State.JsonPath) { Split-Path -Parent $State.JsonPath })

    $Run = Invoke-SDIntegrationCLI -Parameters @{
        OutputFormat = @('Txt')
        OutputPath = $ExplicitOutputPath
    }

    $State = $Run.State

    Assert-SDConfigurationIntegration 'Explicit path and formats - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'Explicit path and formats - No HTML export' 0 $State.HtmlCalls
    Assert-SDConfigurationIntegration 'Explicit path and formats - No JSON export' 0 $State.JsonCalls
    Assert-SDConfigurationIntegration 'Explicit path and formats - Text export' 1 $State.TextCalls
    Assert-SDConfigurationIntegration 'Explicit path and formats - Text directory' $ExplicitOutputPath $(if ($State.TextPath) { Split-Path -Parent $State.TextPath })
    Assert-SDConfigurationIntegration 'Explicit path and formats - Directory created' $true (Test-Path -LiteralPath $ExplicitOutputPath -PathType Container)

    $Run = Invoke-SDIntegrationCLI -Parameters @{
        OpenReport = $false
    }

    Assert-SDConfigurationIntegration 'Configured formats and explicit false - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'Configured formats and explicit false - HTML export' 1 $Run.State.HtmlCalls
    Assert-SDConfigurationIntegration 'Configured formats and explicit false - Opening disabled' $false $Run.State.OpenReport

    $UnusedPath = Join-Path $TemporaryRoot 'unused reports'
    Set-SDIntegrationConfiguration @"
[Reporting]
OutputFormats =
OutputPath = $UnusedPath
OpenReport = true
Theme = Dark
"@

    $Run = Invoke-SDIntegrationCLI
    Assert-SDConfigurationIntegration 'Empty configured formats - No error' $null $Run.ErrorMessage
    Assert-SDConfigurationIntegration 'Empty configured formats - No HTML export' 0 $Run.State.HtmlCalls
    Assert-SDConfigurationIntegration 'Empty configured formats - No JSON export' 0 $Run.State.JsonCalls
    Assert-SDConfigurationIntegration 'Empty configured formats - No text export' 0 $Run.State.TextCalls
    Assert-SDConfigurationIntegration 'Empty configured formats - No directory created' $false (Test-Path -LiteralPath $UnusedPath)

    foreach ($Theme in @('Auto', 'Light', 'Dark')) {
        Set-SDIntegrationConfiguration @"
[Reporting]
OutputFormats = Html
OutputPath = $ConfiguredOutputPath
Theme = $Theme
"@

        $Run = Invoke-SDIntegrationCLI

        Assert-SDConfigurationIntegration "Configured $Theme theme - No error" $null $Run.ErrorMessage
        Assert-SDConfigurationIntegration "Configured $Theme theme - HTML export" 1 $Run.State.HtmlCalls
        Assert-SDConfigurationIntegration "Configured $Theme theme - Theme forwarded" $Theme $Run.State.Theme
    }
}
finally {
    Get-Module SupportDiagnostic |
        Where-Object {
            $_.Path -eq $TemporaryModule
        } |
        Remove-Module -Force

    Remove-Variable `
        -Name SDConfigurationIntegrationState `
        -Scope Global `
        -ErrorAction SilentlyContinue

    if (Test-Path -LiteralPath $TemporaryRoot) {
        Remove-Item `
            -LiteralPath $TemporaryRoot `
            -Recurse `
            -Force
    }

    Import-Module $OriginalModulePath -Force
}

# --------------------------------------------------
# Test summary
# --------------------------------------------------

$Passed = @($Results | Where-Object { $_ -eq $true }).Count
$Failed = @($Results | Where-Object { $_ -eq $false }).Count

Write-Host ''
Write-Host 'Configuration integration test summary'
Write-Host "Total: $($Results.Count)"
Write-Host "Passed: $Passed" -ForegroundColor Green

if ($Failed -gt 0) {
    Write-Host "Failed: $Failed" -ForegroundColor Red
    throw "$Failed configuration integration test(s) failed."
}

Write-Host "Failed: $Failed" -ForegroundColor Green
