$ProjectRoot = Split-Path -Parent $PSScriptRoot

. (Join-Path $PSScriptRoot 'TestHelpers.ps1')

Import-Module (Join-Path $ProjectRoot 'SupportDiagnostic.psm1') -Force -ErrorAction Stop

$script:TotalCount = 0
$script:FailedCount = 0

function Assert-HtmlTest {
    param (
        [string]$Name,
        $Expected,
        $Actual
    )

    $script:TotalCount++

    $Passed = Assert-SDTestResult `
        -TestName $Name `
        -ExpectedResult $Expected `
        -ActualResult $Actual

    if (-not $Passed) {
        $script:FailedCount++
    }
}

function Assert-HtmlContains {
    param (
        [string]$Name,
        [string]$Html,
        [string]$Expected
    )

    Assert-HtmlTest `
        -Name $Name `
        -Expected $true `
        -Actual ($Html.Contains($Expected))
}

function Assert-HtmlNotContains {
    param (
        [string]$Name,
        [string]$Html,
        [string]$Unexpected
    )

    Assert-HtmlTest `
        -Name $Name `
        -Expected $false `
        -Actual ($Html.Contains($Unexpected))
}

function New-HtmlMockDiagnostic {
    $StartedAt = [datetime]::new(2026, 12, 24, 14, 30, 45)

    [PSCustomObject]@{
        StartedAt = $StartedAt
        FinishedAt = $StartedAt.AddSeconds(5)
        Duration = [timespan]::FromSeconds(5)

        System = [PSCustomObject]@{
            ComputerName = 'DEMO-PC-01'
            Manufacturer = 'DEMO & COMPANY'
            Model = 'DEMO <MODEL>'
            SerialNumber = 'DEMO-SN-001'
            BiosVersion = '1.0.0'
            WindowsName = 'Windows 11 Pro'
            WindowsVersion = '24H2'
            WindowsBuild = '26100'
            Architecture = '64-bit'
            LastBootTime = $StartedAt.AddHours(-26)
            UpTime = [timespan]::FromHours(26)
        }

        Hardware = [PSCustomObject]@{
            ProcessorCollectionSucceeded = $true
            MemoryCollectionSucceeded = $true
            VolumeCollectionSucceeded = $true

            ProcessorName = 'DEMO-CPU'
            CoresCount = 8
            ThreadCount = 16

            TotalMemory = 16
            AvailableMemory = 2.32
            UsedMemory = 13.68
            UsedMemoryPercentage = 85.5

            Volumes = @(
                [PSCustomObject]@{
                    VolumeLetter = 'C'
                    VolumeTotalSize = 500
                    VolumeRemainingSize = 125
                    VolumeUsedSpace = 375
                    VolumeFreeSpacePercent = 25
                }
                [PSCustomObject]@{
                    VolumeLetter = 'D'
                    VolumeTotalSize = 1000
                    VolumeRemainingSize = 500
                    VolumeUsedSpace = 500
                    VolumeFreeSpacePercent = 50
                }
            )
        }

        Network = [PSCustomObject]@{
            AdapterCollectionSucceeded = $true
            RouteCollectionSucceeded = $true

            Adapters = @(
                [PSCustomObject]@{
                    InterfaceIndex = 1
                    InterfaceName = 'DEMO-Ethernet'
                    InterfaceDescription = 'DEMO & Network Adapter'
                    InterfaceStatus = 'Up'
                    InterfaceIPV4Address = '192.0.2.10'
                    InterfaceIPPrefixLength = 24
                    InterfaceDefaultGateway = '192.0.2.1'
                    InterfaceDNSServers = @('192.0.2.53')
                    InterfaceDHCPStatus = 'Enabled'
                    HasDefaultRoute = $true
                }
            )
        }

        Connectivity = [PSCustomObject]@{
            Gateway = @(
                [PSCustomObject]@{
                    InterfaceName = 'DEMO-Ethernet'
                    Destination = '192.0.2.1'
                    CollectionSucceeded = $true
                    PacketsSent = 2
                    PacketsReceived = 2
                    AverageResponseTime = 1.5
                    PacketLossPercentage = 0
                    Reachable = $true
                    ErrorMessage = $null
                }
            )

            Internet = [PSCustomObject]@{
                Destination = '198.51.100.10'
                CollectionSucceeded = $true
                PacketsSent = 2
                PacketsReceived = 2
                AverageResponseTime = 12.5
                PacketLossPercentage = 0
                Reachable = $true
                ErrorMessage = $null
            }

            DNS = [PSCustomObject]@{
                DomainName = 'example.com'
                ResolutionSucceeded = $true
                ResolvedAddresses = @('203.0.113.10')
                ResolutionTime = 6.5
                ErrorMessage = $null
            }
        }

        Services = [PSCustomObject]@{
            CollectionSucceed = $true

            Services = @(
                [PSCustomObject]@{
                    ServiceName = 'DemoService'
                    ServiceExists = $true
                    ServiceDisplayName = 'DEMO & Service'
                    ServiceState = 'Running'
                    ServiceStatus = 'OK'
                    ServiceStartMode = 'Auto'
                    ServiceProcessId = 1234
                    ServiceExitCode = 0
                }
                [PSCustomObject]@{
                    ServiceName = 'DemoStoppedService'
                    ServiceExists = $true
                    ServiceDisplayName = 'DEMO Stopped Service'
                    ServiceState = 'Stopped'
                    ServiceStatus = 'OK'
                    ServiceStartMode = 'Manual'
                    ServiceProcessId = 0
                    ServiceExitCode = 0
                }
                [PSCustomObject]@{
                    ServiceName = 'DemoPausedService'
                    ServiceExists = $true
                    ServiceDisplayName = 'DEMO Paused Service'
                    ServiceState = 'Paused'
                    ServiceStatus = 'OK'
                    ServiceStartMode = 'Disabled'
                    ServiceProcessId = 5678
                    ServiceExitCode = 0
                }
            )
        }

        EventLogs = [PSCustomObject]@{
            CollectionSucceeded = $true
            Hours = 24
            StartTime = $StartedAt.AddHours(-24)

            Events = @(
                [PSCustomObject]@{
                    EventID = 1000
                    EventLogName = 'Application'
                    EventProvider = 'DEMO-Provider'
                    EventLevel = 2
                    EventLevelName = 'Error'
                    EventTimeCreation = $StartedAt.AddMinutes(-10)
                    EventMessage = 'DEMO <script>alert("test")</script> & message'
                }
                [PSCustomObject]@{
                    EventID = 1001
                    EventLogName = 'System'
                    EventProvider = 'DEMO-System'
                    EventLevel = 1
                    EventLevelName = 'Critical'
                    EventTimeCreation = $StartedAt.AddMinutes(-20)
                    EventMessage = 'DEMO critical event'
                }
            )
        }

        Analysis = [PSCustomObject]@{
            Memory = @(
                [PSCustomObject]@{
                    ID = 'MEMORY_USED'
                    Status = 'Warning'
                    Target = 'RAM'
                    Message = 'Legacy memory warning'
                    MessageKey = 'Rules.Hardware.Memory.HighUsage'
                    MessageArguments = @(85.5)
                    Value = 85.5
                    Unit = '%'
                }
            )

            Storage = @(
                [PSCustomObject]@{
                    ID = 'DEMO_STORAGE'
                    Status = 'OK'
                    Target = 'C:'
                    Message = 'DEMO storage check'
                    Value = 25
                    Unit = '%'
                }
            )

            Network = @(
                [PSCustomObject]@{
                    ID = 'DEMO_NETWORK'
                    Status = 'OK'
                    Target = 'DEMO-Ethernet'
                    Message = 'DEMO network check'
                    Value = $null
                    Unit = $null
                }
            )

            Connectivity = @(
                [PSCustomObject]@{
                    ID = 'DEMO_CONNECTIVITY'
                    Status = 'OK'
                    Target = 'Internet'
                    Message = 'DEMO connectivity check'
                    Value = 12.5
                    Unit = 'ms'
                }
            )

            Services = @(
                [PSCustomObject]@{
                    ID = 'DEMO_SERVICE'
                    Status = 'OK'
                    Target = 'DemoService'
                    Message = 'DEMO service check'
                    Value = $null
                    Unit = $null
                }
            )

            Event = @(
                [PSCustomObject]@{
                    ID = 'DEMO_EVENT'
                    Status = 'Error'
                    Target = 'DEMO <Event>'
                    Message = 'DEMO & event analysis'
                    Value = 2
                    Unit = 'events'
                }
            )
        }

        Summary = [PSCustomObject]@{
            OK = 4
            Warning = 1
            Error = 1
            Unknown = 0
            Skipped = 0
            Info = 0
            Total = 6
        }
    }
}

function Invoke-HtmlTestGeneration {
    param (
        [PSCustomObject]$Diagnostic,
        [PSCustomObject]$Localization,
        [ValidateSet('Auto', 'Light', 'Dark')]
        [string]$Theme = 'Auto'
    )

    & (Get-Module SupportDiagnostic) {
        param ($Diagnostic, $Localization, $Theme)

        Format-SDHtmlReport `
            -Diagnostic $Diagnostic `
            -Localization $Localization `
            -Theme $Theme
    } $Diagnostic $Localization $Theme
}

function Get-HtmlEncodedText {
    param ([string]$Value)

    [System.Net.WebUtility]::HtmlEncode($Value)
}

function Assert-HtmlTranslation {
    param (
        [string]$Name,
        [string]$Html,
        [string]$Key,
        [PSCustomObject]$Localization
    )

    $Translation = Get-SDLocalizedString `
        -Key $Key `
        -Localization $Localization

    Assert-HtmlTest `
        -Name "$Name translation exists" `
        -Expected $true `
        -Actual ($Translation -ne $Key)

    Assert-HtmlContains `
        -Name $Name `
        -Html $Html `
        -Expected (Get-HtmlEncodedText $Translation)
}

$French = Get-SDLocalization -Language 'fr-FR'
$English = Get-SDLocalization -Language 'en-US'

$Diagnostic = New-HtmlMockDiagnostic

$FrenchHtml = Invoke-HtmlTestGeneration `
    -Diagnostic $Diagnostic `
    -Localization $French

$EnglishHtml = Invoke-HtmlTestGeneration `
    -Diagnostic $Diagnostic `
    -Localization $English


# ==========================================
# 1. Report generation
# ==========================================

Assert-HtmlTest 'FR report is a string' $true ($FrenchHtml -is [string])
Assert-HtmlTest 'EN report is a string' $true ($EnglishHtml -is [string])

Assert-HtmlContains 'FR doctype' $FrenchHtml '<!DOCTYPE html>'
Assert-HtmlContains 'EN doctype' $EnglishHtml '<!DOCTYPE html>'

Assert-HtmlContains 'FR language' $FrenchHtml 'lang="fr-FR"'
Assert-HtmlContains 'EN language' $EnglishHtml 'lang="en-US"'

Assert-HtmlTest 'Different localized reports' $true ($FrenchHtml -cne $EnglishHtml)

Assert-HtmlTest `
    'FR unresolved placeholders' `
    $false `
    ($FrenchHtml -match '\{\{[^{}]+\}\}')

Assert-HtmlTest `
    'EN unresolved placeholders' `
    $false `
    ($EnglishHtml -match '\{\{[^{}]+\}\}')


# ==========================================
# 2. Static template translations
# ==========================================

$TemplatePath = Join-Path $ProjectRoot 'Reports\Templates\index.html'
$Template = Get-Content -Raw -Encoding UTF8 -LiteralPath $TemplatePath

$TranslationKeys = [regex]::Matches(
    $Template,
    '\{\{L:([A-Za-z0-9_.]+)\}\}'
) | ForEach-Object {
    $_.Groups[1].Value
} | Sort-Object -Unique

foreach ($Key in $TranslationKeys) {
    Assert-HtmlTranslation `
        -Name "FR template $Key" `
        -Html $FrenchHtml `
        -Key $Key `
        -Localization $French

    Assert-HtmlTranslation `
        -Name "EN template $Key" `
        -Html $EnglishHtml `
        -Key $Key `
        -Localization $English
}


# ==========================================
# 3. Navigation and assets
# ==========================================

$Panels = @(
    'overview',
    'system',
    'hardware',
    'network',
    'services',
    'events'
)

foreach ($Panel in $Panels) {
    Assert-HtmlContains "FR panel $Panel" $FrenchHtml "id=`"$Panel`""
    Assert-HtmlContains "EN panel $Panel" $EnglishHtml "id=`"$Panel`""

    Assert-HtmlContains "FR navigation $Panel" $FrenchHtml "data-tab=`"$Panel`""
    Assert-HtmlContains "EN navigation $Panel" $EnglishHtml "data-tab=`"$Panel`""
}

foreach ($Report in @(
    @{ Language = 'FR'; Html = $FrenchHtml }
    @{ Language = 'EN'; Html = $EnglishHtml }
)) {
    $Language = $Report.Language
    $Html = $Report.Html

    Assert-HtmlContains "$Language inline CSS" $Html '<style>'
    Assert-HtmlContains "$Language inline JavaScript" $Html '<script>'

    Assert-HtmlNotContains `
        "$Language external CSS removed" `
        $Html `
        '<link rel="stylesheet" href="style.css">'

    Assert-HtmlNotContains `
        "$Language external JavaScript removed" `
        $Html `
        '<script src="main.js"></script>'

    Assert-HtmlContains "$Language light theme" $Html 'data-theme="light"'
    Assert-HtmlContains "$Language dark theme" $Html 'data-theme="dark"'
    Assert-HtmlContains "$Language auto theme" $Html 'data-theme="auto"'
    Assert-HtmlContains "$Language default initial theme" $Html 'data-initial-theme="auto"'
    Assert-HtmlNotContains "$Language obsolete theme storage key removed" $Html 'sd-report-theme'
    Assert-HtmlNotContains "$Language localStorage not used" $Html 'localStorage'
}


# ==========================================
# 4. Global status and summary
# ==========================================

Assert-HtmlTranslation `
    'FR global error status' `
    $FrenchHtml `
    'HtmlReport.Status.Global.Error' `
    $French

Assert-HtmlTranslation `
    'EN global error status' `
    $EnglishHtml `
    'HtmlReport.Status.Global.Error' `
    $English

Assert-HtmlContains 'FR global error class' $FrenchHtml 'report-status status-error'
Assert-HtmlContains 'EN global error class' $EnglishHtml 'report-status status-error'

Assert-HtmlContains 'FR total checks' $FrenchHtml '6 contr&#244;les'
Assert-HtmlContains 'EN total checks' $EnglishHtml '6 checks'

Assert-HtmlContains 'FR warning count' $FrenchHtml '1 avertissement'
Assert-HtmlContains 'EN warning count' $EnglishHtml '1 warning'

Assert-HtmlContains 'FR error count' $FrenchHtml '1 erreur'
Assert-HtmlContains 'EN error count' $EnglishHtml '1 error'

Assert-HtmlContains `
    'FR attention count' `
    $FrenchHtml `
    (Get-HtmlEncodedText '2 résultats')

Assert-HtmlContains 'EN attention count' $EnglishHtml '2 results'

Assert-HtmlContains 'FR duration' $FrenchHtml '5 secondes'
Assert-HtmlContains 'EN duration' $EnglishHtml '5 seconds'


# ==========================================
# 5. System information
# ==========================================

foreach ($Report in @(
    @{ Language = 'FR'; Html = $FrenchHtml }
    @{ Language = 'EN'; Html = $EnglishHtml }
)) {
    $Language = $Report.Language
    $Html = $Report.Html

    Assert-HtmlContains "$Language computer name" $Html 'DEMO-PC-01'
    Assert-HtmlContains "$Language manufacturer" $Html 'DEMO &amp; COMPANY'
    Assert-HtmlContains "$Language model" $Html 'DEMO &lt;MODEL&gt;'
    Assert-HtmlContains "$Language serial number" $Html 'DEMO-SN-001'
    Assert-HtmlContains "$Language Windows name" $Html 'Windows 11 Pro'
    Assert-HtmlContains "$Language Windows build" $Html '26100'
    Assert-HtmlContains "$Language architecture" $Html '64-bit'

    Assert-HtmlNotContains "$Language raw model" $Html 'DEMO <MODEL>'
    Assert-HtmlNotContains "$Language raw manufacturer" $Html 'DEMO & COMPANY'
}

$FrenchCulture = [cultureinfo]::GetCultureInfo('fr-FR')
$EnglishCulture = [cultureinfo]::GetCultureInfo('en-US')

Assert-HtmlContains `
    'FR report date' `
    $FrenchHtml `
    (Get-HtmlEncodedText ($Diagnostic.StartedAt.ToString('g', $FrenchCulture)))

Assert-HtmlContains `
    'EN report date' `
    $EnglishHtml `
    (Get-HtmlEncodedText ($Diagnostic.StartedAt.ToString('g', $EnglishCulture)))

Assert-HtmlContains `
    'FR last boot time' `
    $FrenchHtml `
    (Get-HtmlEncodedText ($Diagnostic.System.LastBootTime.ToString('g', $FrenchCulture)))

Assert-HtmlContains `
    'EN last boot time' `
    $EnglishHtml `
    (Get-HtmlEncodedText ($Diagnostic.System.LastBootTime.ToString('g', $EnglishCulture)))


# ==========================================
# 6. Hardware formatting
# ==========================================

Assert-HtmlContains 'FR processor' $FrenchHtml 'DEMO-CPU'
Assert-HtmlContains 'EN processor' $EnglishHtml 'DEMO-CPU'

Assert-HtmlContains `
    'FR cores' `
    $FrenchHtml `
    (Get-HtmlEncodedText '8 cœurs')

Assert-HtmlContains 'EN cores' $EnglishHtml '8 cores'

Assert-HtmlContains 'FR memory size' $FrenchHtml '13,68 GiB'
Assert-HtmlContains 'EN memory size' $EnglishHtml '13.68 GiB'

Assert-HtmlContains 'FR memory percentage' $FrenchHtml '85,5 %'
Assert-HtmlContains 'EN memory percentage' $EnglishHtml '85.5 %'

Assert-HtmlContains 'FR invariant CSS percentage' $FrenchHtml 'width: 85.5%'
Assert-HtmlContains 'EN invariant CSS percentage' $EnglishHtml 'width: 85.5%'

Assert-HtmlNotContains 'FR invalid CSS percentage' $FrenchHtml 'width: 85,5%'

Assert-HtmlContains 'FR storage capacity' $FrenchHtml '500 GiB'
Assert-HtmlContains 'EN storage capacity' $EnglishHtml '500 GiB'

Assert-HtmlContains 'FR storage usage' $FrenchHtml '75 %'
Assert-HtmlContains 'EN storage usage' $EnglishHtml '75 %'


# ==========================================
# 7. Network and connectivity
# ==========================================

Assert-HtmlContains 'FR interface name' $FrenchHtml 'DEMO-Ethernet'
Assert-HtmlContains 'EN interface name' $EnglishHtml 'DEMO-Ethernet'

Assert-HtmlContains `
    'FR interface description encoding' `
    $FrenchHtml `
    'DEMO &amp; Network Adapter'

Assert-HtmlContains `
    'EN interface description encoding' `
    $EnglishHtml `
    'DEMO &amp; Network Adapter'

Assert-HtmlContains 'FR IPv4' $FrenchHtml '192.0.2.10'
Assert-HtmlContains 'EN IPv4' $EnglishHtml '192.0.2.10'

Assert-HtmlContains 'FR gateway' $FrenchHtml '192.0.2.1'
Assert-HtmlContains 'EN gateway' $EnglishHtml '192.0.2.1'

Assert-HtmlContains 'FR DNS server' $FrenchHtml '192.0.2.53'
Assert-HtmlContains 'EN DNS server' $EnglishHtml '192.0.2.53'

Assert-HtmlContains 'FR internet latency' $FrenchHtml '12,5 ms'
Assert-HtmlContains 'EN internet latency' $EnglishHtml '12.5 ms'

Assert-HtmlTranslation `
    'FR reachable connectivity' `
    $FrenchHtml `
    'HtmlReport.Status.Connectivity.Reachable' `
    $French

Assert-HtmlTranslation `
    'EN reachable connectivity' `
    $EnglishHtml `
    'HtmlReport.Status.Connectivity.Reachable' `
    $English

Assert-HtmlTranslation `
    'FR DNS operational' `
    $FrenchHtml `
    'HtmlReport.Status.DNS.Succeeded' `
    $French

Assert-HtmlTranslation `
    'EN DNS operational' `
    $EnglishHtml `
    'HtmlReport.Status.DNS.Succeeded' `
    $English


# ==========================================
# 8. Services
# ==========================================

$ServiceKeys = @(
    'HtmlReport.Services.States.Running'
    'HtmlReport.Services.States.Stopped'
    'HtmlReport.Services.States.Paused'
    'HtmlReport.Services.StartModes.Auto'
    'HtmlReport.Services.StartModes.Manual'
    'HtmlReport.Services.StartModes.Disabled'
)

foreach ($Key in $ServiceKeys) {
    Assert-HtmlTranslation "FR $Key" $FrenchHtml $Key $French
    Assert-HtmlTranslation "EN $Key" $EnglishHtml $Key $English
}

Assert-HtmlContains 'FR service name' $FrenchHtml 'DemoService'
Assert-HtmlContains 'EN service name' $EnglishHtml 'DemoService'

Assert-HtmlContains 'FR service encoding' $FrenchHtml 'DEMO &amp; Service'
Assert-HtmlContains 'EN service encoding' $EnglishHtml 'DEMO &amp; Service'

Assert-HtmlContains 'FR service PID' $FrenchHtml '1234'
Assert-HtmlContains 'EN service PID' $EnglishHtml '1234'


# ==========================================
# 9. Event logs
# ==========================================

$EventKeys = @(
    'HtmlReport.EventLogs.Collection.Succeeded'
    'HtmlReport.EventLogs.Levels.Critical'
    'HtmlReport.EventLogs.Levels.Error'
    'HtmlReport.EventLogs.Labels.ShowMessage'
)

foreach ($Key in $EventKeys) {
    Assert-HtmlTranslation "FR $Key" $FrenchHtml $Key $French
    Assert-HtmlTranslation "EN $Key" $EnglishHtml $Key $English
}

Assert-HtmlContains 'FR event period' $FrenchHtml '24 heures'
Assert-HtmlContains 'EN event period' $EnglishHtml '24 hours'

Assert-HtmlContains 'FR event provider' $FrenchHtml 'DEMO-Provider'
Assert-HtmlContains 'EN event provider' $EnglishHtml 'DEMO-Provider'

$EventMessage = $Diagnostic.EventLogs.Events[0].EventMessage
$EncodedEventMessage = Get-HtmlEncodedText $EventMessage

Assert-HtmlContains 'FR encoded event message' $FrenchHtml $EncodedEventMessage
Assert-HtmlContains 'EN encoded event message' $EnglishHtml $EncodedEventMessage

Assert-HtmlNotContains `
    'FR event script injection' `
    $FrenchHtml `
    '<script>alert("test")</script>'

Assert-HtmlNotContains `
    'EN event script injection' `
    $EnglishHtml `
    '<script>alert("test")</script>'

$EventDate = $Diagnostic.EventLogs.Events[0].EventTimeCreation

Assert-HtmlContains `
    'FR event date with seconds' `
    $FrenchHtml `
    (Get-HtmlEncodedText ($EventDate.ToString('G', $FrenchCulture)))

Assert-HtmlContains `
    'EN event date with seconds' `
    $EnglishHtml `
    (Get-HtmlEncodedText ($EventDate.ToString('G', $EnglishCulture)))


# ==========================================
# 10. Analysis results
# ==========================================

$FrenchMessage = Get-SDLocalizedString `
    -Key 'Rules.Hardware.Memory.HighUsage' `
    -Arguments @(85.5) `
    -Localization $French

$EnglishMessage = Get-SDLocalizedString `
    -Key 'Rules.Hardware.Memory.HighUsage' `
    -Arguments @(85.5) `
    -Localization $English

Assert-HtmlContains `
    'FR localized analysis message' `
    $FrenchHtml `
    (Get-HtmlEncodedText $FrenchMessage)

Assert-HtmlContains `
    'EN localized analysis message' `
    $EnglishHtml `
    (Get-HtmlEncodedText $EnglishMessage)

Assert-HtmlNotContains `
    'FR legacy message replaced' `
    $FrenchHtml `
    'Legacy memory warning'

Assert-HtmlNotContains `
    'EN legacy message replaced' `
    $EnglishHtml `
    'Legacy memory warning'

Assert-HtmlContains `
    'FR legacy analysis target encoding' `
    $FrenchHtml `
    'DEMO &lt;Event&gt;'

Assert-HtmlContains `
    'EN legacy analysis target encoding' `
    $EnglishHtml `
    'DEMO &lt;Event&gt;'

Assert-HtmlContains `
    'FR legacy analysis message encoding' `
    $FrenchHtml `
    'DEMO &amp; event analysis'

Assert-HtmlContains `
    'EN legacy analysis message encoding' `
    $EnglishHtml `
    'DEMO &amp; event analysis'

Assert-HtmlContains `
    'FR analysis event count' `
    $FrenchHtml `
    (Get-HtmlEncodedText '2 événements')

Assert-HtmlContains 'EN analysis event count' $EnglishHtml '2 events'


# ==========================================
# 11. JavaScript localization
# ==========================================

$JavaScriptTranslations = @{
    'data-panel-not-found' = 'HtmlReport.JavaScript.PanelNotFound'
}

foreach ($Attribute in $JavaScriptTranslations.Keys) {
    $Key = $JavaScriptTranslations[$Attribute]

    $FrenchTranslation = Get-SDLocalizedString `
        -Key $Key `
        -Localization $French

    $EnglishTranslation = Get-SDLocalizedString `
        -Key $Key `
        -Localization $English

    $FrenchAttribute = '{0}="{1}"' -f `
        $Attribute, (Get-HtmlEncodedText $FrenchTranslation)

    $EnglishAttribute = '{0}="{1}"' -f `
        $Attribute, (Get-HtmlEncodedText $EnglishTranslation)

    Assert-HtmlContains `
        "FR JavaScript attribute $Attribute" `
        $FrenchHtml `
        $FrenchAttribute

    Assert-HtmlContains `
        "EN JavaScript attribute $Attribute" `
        $EnglishHtml `
        $EnglishAttribute
}

Assert-HtmlContains `
    'JavaScript panel translation usage' `
    $EnglishHtml `
    'translations.panelNotFound.replace'

foreach ($Report in @(
    @{ Language = 'FR'; Html = $FrenchHtml }
    @{ Language = 'EN'; Html = $EnglishHtml }
)) {
    $Language = $Report.Language
    $Html = $Report.Html

    Assert-HtmlContains "$Language reads initial theme" $Html 'htmlElement.dataset.initialTheme'
    Assert-HtmlContains "$Language validates initial theme" $Html 'availableThemes.includes(initialTheme)'
    Assert-HtmlContains "$Language initializes fallback to auto" $Html ': "auto"'
    Assert-HtmlContains "$Language updates theme buttons" $Html 'updateThemeButtons(currentTheme)'
    Assert-HtmlContains "$Language applies selected theme" $Html 'applyTheme(currentTheme)'
    Assert-HtmlNotContains "$Language no old save error attribute" $Html 'data-theme-save-failed'
    Assert-HtmlNotContains "$Language no old load error attribute" $Html 'data-theme-load-failed'
}

foreach ($Localization in @($French, $English)) {
    foreach ($Theme in @('Auto', 'Light', 'Dark', 'dArK')) {
        $ThemeHtml = Invoke-HtmlTestGeneration -Diagnostic $Diagnostic -Localization $Localization -Theme $Theme
        $ExpectedTheme = 'data-initial-theme="{0}"' -f $Theme.ToLowerInvariant()

        Assert-HtmlContains "$($Localization.Language) configured theme $Theme" $ThemeHtml $ExpectedTheme
        Assert-HtmlTest "$($Localization.Language) theme placeholder resolved ($Theme)" $false ($ThemeHtml -match '\{\{[^{}]+\}\}')
    }
}

Assert-HtmlNotContains `
    'JavaScript hardcoded French panel error' `
    $EnglishHtml `
    'console.error(`Panneau introuvable'


# ==========================================
# 12. Empty diagnostic sections
# ==========================================

$EmptyDiagnostic = New-HtmlMockDiagnostic

$EmptyDiagnostic.Hardware.Volumes = @()
$EmptyDiagnostic.Network.Adapters = @()
$EmptyDiagnostic.Services.Services = @()
$EmptyDiagnostic.EventLogs.Events = @()

$EmptyDiagnostic.Connectivity = [PSCustomObject]@{
    Gateway = @()
    Internet = $null
    DNS = $null
}

foreach ($Property in $EmptyDiagnostic.Analysis.PSObject.Properties) {
    $Property.Value = @()
}

foreach ($Property in $EmptyDiagnostic.Summary.PSObject.Properties) {
    $Property.Value = 0
}

$EmptyFrenchHtml = Invoke-HtmlTestGeneration $EmptyDiagnostic $French
$EmptyEnglishHtml = Invoke-HtmlTestGeneration $EmptyDiagnostic $English

$EmptyKeys = @(
    'HtmlReport.Messages.NoAnalysisResults'
    'HtmlReport.Messages.NoAttentionPoints'
    'HtmlReport.Messages.NoStorageVolumes'
    'HtmlReport.Messages.NoNetworkInterfaces'
    'HtmlReport.Messages.NoActiveInterface'
    'HtmlReport.Messages.NoConnectivityResults'
    'HtmlReport.Messages.NoServices'
    'HtmlReport.Messages.NoEvents'
)

foreach ($Key in $EmptyKeys) {
    Assert-HtmlTranslation "FR empty $Key" $EmptyFrenchHtml $Key $French
    Assert-HtmlTranslation "EN empty $Key" $EmptyEnglishHtml $Key $English
}

Assert-HtmlTest `
    'FR empty report unresolved placeholders' `
    $false `
    ($EmptyFrenchHtml -match '\{\{[^{}]+\}\}')

Assert-HtmlTest `
    'EN empty report unresolved placeholders' `
    $false `
    ($EmptyEnglishHtml -match '\{\{[^{}]+\}\}')


# ==========================================
# 13. Null entries
# ==========================================

$NullDiagnostic = New-HtmlMockDiagnostic

$NullDiagnostic.Hardware.Volumes = @($null)
$NullDiagnostic.Network.Adapters = @($null)
$NullDiagnostic.Services.Services = @($null)
$NullDiagnostic.EventLogs.Events = @($null)

foreach ($Property in $NullDiagnostic.Analysis.PSObject.Properties) {
    $Property.Value = @($null)
}

foreach ($Property in $NullDiagnostic.Summary.PSObject.Properties) {
    $Property.Value = 0
}

$NullFrenchHtml = Invoke-HtmlTestGeneration $NullDiagnostic $French
$NullEnglishHtml = Invoke-HtmlTestGeneration $NullDiagnostic $English

$NullKeys = @(
    'HtmlReport.Messages.NoAnalysisResults'
    'HtmlReport.Messages.NoAttentionPoints'
    'HtmlReport.Messages.NoStorageVolumes'
    'HtmlReport.Messages.NoNetworkInterfaces'
    'HtmlReport.Messages.NoServices'
    'HtmlReport.Messages.NoEvents'
)

foreach ($Key in $NullKeys) {
    Assert-HtmlTranslation "FR null $Key" $NullFrenchHtml $Key $French
    Assert-HtmlTranslation "EN null $Key" $NullEnglishHtml $Key $English
}

$EventDetails = & (Get-Module SupportDiagnostic) {
    param ($Diagnostic, $Localization)

    Get-SDHtmlEventDetails `
        -Diagnostic $Diagnostic `
        -Localization $Localization
} $NullDiagnostic $French

Assert-HtmlTest `
    'Null events count' `
    0 `
    $EventDetails['{{EVENT_COUNT}}']


# ==========================================
# 14. HTML export
# ==========================================

$TempDirectory = Join-Path `
    ([System.IO.Path]::GetTempPath()) `
    ("SD-HtmlTests-" + [guid]::NewGuid().ToString())

New-Item -ItemType Directory -Path $TempDirectory -ErrorAction Stop |
    Out-Null

try {
    foreach ($Localization in @($French, $English)) {
        $Language = $Localization.Language

        $ExportPath = Join-Path `
            $TempDirectory `
            "report-[$Language].html"

        $ExportOutput = & (Get-Module SupportDiagnostic) {
            param ($Diagnostic, $Path, $Localization)

            Export-SDHtmlReport `
                -Diagnostic $Diagnostic `
                -Path $Path `
                -Localization $Localization `
                -Theme 'Dark'
        } $Diagnostic $ExportPath $Localization 6>&1

        Assert-HtmlTest `
            "$Language export file exists" `
            $true `
            (Test-Path -LiteralPath $ExportPath -PathType Leaf)

        $ExportedHtml = Get-Content `
            -Raw `
            -Encoding UTF8 `
            -LiteralPath $ExportPath

        Assert-HtmlContains `
            "$Language exported report language" `
            $ExportedHtml `
            "lang=`"$Language`""

        Assert-HtmlTest `
            "$Language exported report placeholders" `
            $false `
            ($ExportedHtml -match '\{\{[^{}]+\}\}')

        Assert-HtmlContains "$Language exported report theme" $ExportedHtml 'data-initial-theme="dark"'

        $SuccessMessage = Get-SDLocalizedString `
            -Key 'HtmlReport.Export.SaveSucceeded' `
            -Localization $Localization

        Assert-HtmlContains `
            "$Language export success message" `
            ($ExportOutput | Out-String) `
            $SuccessMessage

        $InvalidPath = Join-Path `
            $TempDirectory `
            'missing-directory\report.html'

        $CaughtError = ''

        try {
            & (Get-Module SupportDiagnostic) {
                param ($Diagnostic, $Path, $Localization)

                Export-SDHtmlReport `
                    -Diagnostic $Diagnostic `
                    -Path $Path `
                    -Localization $Localization
            } $Diagnostic $InvalidPath $Localization
        }
        catch {
            $CaughtError = $_.Exception.Message
        }

        $ExpectedError = Get-SDLocalizedString `
            -Key 'HtmlReport.Export.SaveFailed' `
            -Localization $Localization

        Assert-HtmlContains `
            "$Language export failure message" `
            $CaughtError `
            $ExpectedError
    }
}
finally {
    Remove-Item `
        -LiteralPath $TempDirectory `
        -Recurse `
        -Force `
        -ErrorAction SilentlyContinue
}


# ==========================================
# 15. Original diagnostic preservation
# ==========================================

Assert-HtmlTest `
    'Original analysis status preserved' `
    'Warning' `
    $Diagnostic.Analysis.Memory[0].Status

Assert-HtmlTest `
    'Original analysis message preserved' `
    'Legacy memory warning' `
    $Diagnostic.Analysis.Memory[0].Message

Assert-HtmlTest `
    'Original memory percentage preserved' `
    85.5 `
    $Diagnostic.Hardware.UsedMemoryPercentage

Assert-HtmlTest `
    'Original service state preserved' `
    'Running' `
    $Diagnostic.Services.Services[0].ServiceState

Assert-HtmlTest `
    'Original event level preserved' `
    2 `
    $Diagnostic.EventLogs.Events[0].EventLevel

Assert-HtmlTest `
    'Original event message preserved' `
    $EventMessage `
    $Diagnostic.EventLogs.Events[0].EventMessage


# ==========================================
# Final results
# ==========================================

Write-Host ''
Write-Host '========================================'
Write-Host 'HTML LOCALIZATION TEST RESULTS'
Write-Host '========================================'

$PassedCount = $script:TotalCount - $script:FailedCount

Write-Host "Total:  $script:TotalCount"
Write-Host "Passed: $PassedCount" -ForegroundColor Green

if ($script:FailedCount -gt 0) {
    Write-Host "Failed: $script:FailedCount" -ForegroundColor Red

    throw "$script:FailedCount/$script:TotalCount HTML localization tests failed."
}

Write-Host 'Failed: 0' -ForegroundColor Green

Write-Host `
    "All $script:TotalCount HTML localization tests passed." `
    -ForegroundColor Green