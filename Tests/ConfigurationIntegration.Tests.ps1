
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
        Language = $null
        FallbackLanguage = $null
        ViewMode = $null
        OpenReport = $null
        Diagnostic = $null
    }

    $Arguments = $Parameters.Clone()
    $Arguments.OutputPath = $TemporaryRoot

    $ErrorMessage = $null

    try {
        & $TemporaryCLI @Arguments | Out-Null
    }
    catch {
        $ErrorMessage = $_.Exception.Message
    }

    return [PSCustomObject]@{
        State = $global:SDConfigurationIntegrationState
        ErrorMessage = $ErrorMessage
    }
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
        Volumes = @()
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
    param($Localization)

    return [PSCustomObject]@{
        CollectionSucceed = $true
        Services = @()
    }
}

function Get-SDEventLogInfo {
    param($Localization)

    return [PSCustomObject]@{
        CollectionSucceeded = $true
        Hours = 24
        StartTime = [datetime]'2026-01-01T00:00:00'
        Events = @()
    }
}

function Get-SDInternetConnectivity {
    param(
        [string]$Destination,
        [int]$PacketsSent = 2
    )

    $global:SDConfigurationIntegrationState.InternetCalls++
    $global:SDConfigurationIntegrationState.InternetPingCount = $PacketsSent

    return [PSCustomObject]@{
        Destination = '198.51.100.10'
        CollectionSucceeded = $true
        PacketsSent = $PacketsSent
        PacketsReceived = $PacketsSent
        AverageResponseTime = 20.0
        PacketLossPercentage = 0.0
        Reachable = $true
        ErrorMessage = $null
    }
}

function Get-SDGatewayConnectivity {
    param(
        $NetworkInfo,
        [int]$PacketsSent = 2
    )

    $global:SDConfigurationIntegrationState.GatewayCalls++
    $global:SDConfigurationIntegrationState.GatewayPingCount = $PacketsSent

    return [PSCustomObject]@{
        InterfaceName = 'Demo Ethernet'
        Gateway = '192.0.2.1'
        CollectionSucceeded = $true
        PacketsSent = $PacketsSent
        PacketsReceived = $PacketsSent
        AverageResponseTime = 1.0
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
# Invoke-SDDiagnostic and Invoke-SDMemoryAnalysis
# remain the real production functions.
# --------------------------------------------------

function Invoke-SDStorageAnalysis {
    param($Hardware)
}

function Invoke-SDNetworkAnalysis {
    param($Network)
}

function Invoke-SDServiceAnalysis {
    param($Services)
}

function Invoke-SDEventLogAnalysis {
    param($EventLogInfo)
}

function Invoke-SDConnectivityAnalysis {
    param(
        $GatewayConnectivity,
        $InternetConnectivity,
        $DNSConnectivity
    )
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
        [switch]$Open
    )

    $global:SDConfigurationIntegrationState.HtmlCalls++
    $global:SDConfigurationIntegrationState.OpenReport = $Open.IsPresent
}

function Export-SDJsonReport {
    [CmdletBinding()]
    param(
        $Diagnostic,
        $Path,
        $Localization
    )

    $global:SDConfigurationIntegrationState.JsonCalls++
}

function Export-SDTextReport {
    [CmdletBinding()]
    param(
        $Diagnostic,
        $Path,
        $Localization
    )

    $global:SDConfigurationIntegrationState.TextCalls++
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
    Assert-SDConfigurationIntegration 'Default - Memory status at 90%' 'Warning' $State.Diagnostic.Analysis.Memory[0].Status
    Assert-SDConfigurationIntegration 'Default - HTML exports' 0 $State.HtmlCalls
    Assert-SDConfigurationIntegration 'Default - JSON exports' 0 $State.JsonCalls
    Assert-SDConfigurationIntegration 'Default - Text exports' 0 $State.TextCalls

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

[Network]
DNSDomain = example.org
PingCount = 5

[Reporting]
ViewMode = Summary
OpenReport = true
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
    Assert-SDConfigurationIntegration 'Custom - Memory status at 70%' 'Warning' $State.Diagnostic.Analysis.Memory[0].Status
    Assert-SDConfigurationIntegration 'Custom - HTML exports' 1 $State.HtmlCalls
    Assert-SDConfigurationIntegration 'Custom - JSON exports' 1 $State.JsonCalls
    Assert-SDConfigurationIntegration 'Custom - Text exports' 1 $State.TextCalls
    Assert-SDConfigurationIntegration 'Custom - Open HTML report' $true $State.OpenReport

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
            $Run.State.Diagnostic.Analysis.Memory[0].Status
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
    Assert-SDConfigurationIntegration 'Partial - Default memory thresholds' 'Warning' $State.Diagnostic.Analysis.Memory[0].Status
    Assert-SDConfigurationIntegration 'Partial - Default report opening' $false $State.OpenReport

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
        $Diagnostic.Analysis.Memory[0].Status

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
        Network = @{
            DNSDomain = 'example.net'
            PingCount = 3
        }
        Reporting = @{
            ViewMode = 'Detailed'
            OpenReport = $false
        }
    }

    $Diagnostic = Invoke-SDDiagnostic `
        -Localization $Localization `
        -Configuration $ExplicitConfiguration

    Assert-SDConfigurationIntegration `
        'Direct module override - Memory status' `
        'OK' `
        $Diagnostic.Analysis.Memory[0].Status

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
