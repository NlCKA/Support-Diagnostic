$ProjectRoot = Split-Path -Parent $PSScriptRoot

. (Join-Path $PSScriptRoot 'TestHelpers.ps1')

Import-Module (Join-Path $ProjectRoot 'SupportDiagnostic.psm1') -Force -ErrorAction Stop

$script:TotalCount = 0
$script:FailedCount = 0

function Assert-JsonTest {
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

function Assert-JsonContains {
    param (
        [string]$Name,
        [string]$Content,
        [string]$Expected
    )

    Assert-JsonTest `
        -Name $Name `
        -Expected $true `
        -Actual ($Content.Contains($Expected))
}

function Assert-JsonNotContains {
    param (
        [string]$Name,
        [string]$Content,
        [string]$Unexpected
    )

    Assert-JsonTest `
        -Name $Name `
        -Expected $false `
        -Actual ($Content.Contains($Unexpected))
}

function Assert-JsonException {
    param (
        [string]$Name,
        [scriptblock]$Action,
        [string]$ExpectedMessage
    )

    $CaughtError = ''

    try {
        & $Action | Out-Null
    }
    catch {
        $CaughtError = $_.Exception.Message
    }

    Assert-JsonTest `
        -Name "$Name exception thrown" `
        -Expected $true `
        -Actual (-not [string]::IsNullOrWhiteSpace($CaughtError))

    Assert-JsonContains `
        -Name "$Name localized message" `
        -Content $CaughtError `
        -Expected $ExpectedMessage
}

function New-LegacyJsonDiagnostic {
    $StartedAt = [datetime]::new(
        2026, 12, 20, 14, 30, 45,
        [DateTimeKind]::Utc
    )

    [PSCustomObject]@{
        StartedAt = $StartedAt
        FinishedAt = $StartedAt.AddSeconds(5)
        Duration = [timespan]::FromSeconds(5)

        System = [PSCustomObject]@{
            ComputerName = 'DEMO-PC-01'
            Manufacturer = 'DEMO-MANUFACTURER'
            Model = 'DEMO-MODEL'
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
            )
        }

        Network = [PSCustomObject]@{
            AdapterCollectionSucceeded = $true
            RouteCollectionSucceeded = $true

            Adapters = @(
                [PSCustomObject]@{
                    InterfaceIndex = 1
                    InterfaceName = 'DEMO-Ethernet'
                    InterfaceDescription = 'DEMO Network Adapter'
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
                    ServiceDisplayName = 'DEMO Service'
                    ServiceState = 'Running'
                    ServiceStatus = 'OK'
                    ServiceStartMode = 'Auto'
                    ServiceProcessId = 1234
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
                    EventMessage = 'Ancien événement Windows fictif'
                }
            )
        }

        Analysis = [PSCustomObject]@{
            Memory = @(
                [PSCustomObject]@{
                    ID = 'MEMORY_USED'
                    Status = 'Warning'
                    Target = 'Mémoire vive'
                    Message = 'Utilisation élevée de la mémoire vive'
                    Value = 85.5
                    Unit = '%'
                }
            )

            Storage = @(
                [PSCustomObject]@{
                    ID = 'DEMO_STORAGE'
                    Status = 'OK'
                    Target = 'C:'
                    Message = 'Espace disque suffisant'
                    Value = 25
                    Unit = '%'
                }
            )

            Network = @(
                [PSCustomObject]@{
                    ID = 'DEMO_NETWORK'
                    Status = 'OK'
                    Target = 'DEMO-Ethernet'
                    Message = 'Interface réseau opérationnelle'
                    Value = $null
                    Unit = $null
                }
            )

            Connectivity = @(
                [PSCustomObject]@{
                    ID = 'DEMO_CONNECTIVITY'
                    Status = 'OK'
                    Target = 'Internet'
                    Message = 'Connexion Internet disponible'
                    Value = 12.5
                    Unit = 'ms'
                }
            )

            Services = @(
                [PSCustomObject]@{
                    ID = 'DEMO_SERVICE'
                    Status = 'OK'
                    Target = 'DemoService'
                    Message = 'Service opérationnel'
                    Value = $null
                    Unit = $null
                }
            )

            Event = @(
                [PSCustomObject]@{
                    ID = 'DEMO_EVENT'
                    Status = 'Warning'
                    Target = 'Journaux Windows'
                    Message = 'Des événements ont été détectés'
                    Value = 1
                    Unit = 'événements'
                }
            )
        }

        Summary = [PSCustomObject]@{
            OK = 4
            Warning = 2
            Error = 0
            Unknown = 0
            Skipped = 0
            Info = 0
            Total = 6
        }
    }
}

function New-LocalizedJsonDiagnostic {
    $Diagnostic = New-LegacyJsonDiagnostic

    $Diagnostic.Analysis.Memory[0] = [PSCustomObject]@{
        ID = 'MEMORY_USED'
        Status = 'Warning'
        Target = 'Mémoire vive'
        TargetKey = $null
        Message = 'Utilisation élevée de la mémoire vive'
        MessageKey = 'Rules.Hardware.Memory.HighUsage'
        MessageArguments = @(85.5)
        Value = 85.5
        Unit = '%'
    }

    return $Diagnostic
}

function Invoke-JsonTestImport {
    param (
        [string]$Path,
        [PSCustomObject]$Localization
    )

    & (Get-Module SupportDiagnostic) {
        param ($Path, $Localization)

        Import-SDJsonReport `
            -Path $Path `
            -Localization $Localization
    } $Path $Localization
}

function Invoke-JsonTestExport {
    param (
        [PSCustomObject]$Diagnostic,
        [string]$Path,
        [PSCustomObject]$Localization
    )

    & (Get-Module SupportDiagnostic) {
        param ($Diagnostic, $Path, $Localization)

        Export-SDJsonReport `
            -Diagnostic $Diagnostic `
            -Path $Path `
            -Localization $Localization
    } $Diagnostic $Path $Localization
}

function Invoke-JsonTestTextReport {
    param (
        [PSCustomObject]$Diagnostic,
        [PSCustomObject]$Localization
    )

    & (Get-Module SupportDiagnostic) {
        param ($Diagnostic, $Localization)

        Format-SDTextReport `
            -Diagnostic $Diagnostic `
            -Localization $Localization
    } $Diagnostic $Localization
}

function Invoke-JsonTestHtmlReport {
    param (
        [PSCustomObject]$Diagnostic,
        [PSCustomObject]$Localization
    )

    & (Get-Module SupportDiagnostic) {
        param ($Diagnostic, $Localization)

        Format-SDHtmlReport `
            -Diagnostic $Diagnostic `
            -Localization $Localization
    } $Diagnostic $Localization
}

function Write-JsonTestFile {
    param (
        [PSCustomObject]$Diagnostic,
        [string]$Path
    )

    $Diagnostic |
        ConvertTo-Json -Depth 10 -ErrorAction Stop |
        Set-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction Stop
}

function Get-JsonTestTranslation {
    param (
        [string]$Key,
        [PSCustomObject]$Localization
    )

    $Translation = Get-SDLocalizedString `
        -Key $Key `
        -Localization $Localization

    Assert-JsonTest `
        -Name "$($Localization.Language) translation $Key" `
        -Expected $true `
        -Actual ($Translation -ne $Key)

    return $Translation
}

function Get-JsonHtmlEncodedText {
    param ([string]$Value)

    [System.Net.WebUtility]::HtmlEncode($Value)
}

$French = Get-SDLocalization -Language 'fr-FR'
$English = Get-SDLocalization -Language 'en-US'

$LegacyDiagnostic = New-LegacyJsonDiagnostic
$LocalizedDiagnostic = New-LocalizedJsonDiagnostic

$TempDirectory = Join-Path `
    ([System.IO.Path]::GetTempPath()) `
    ("SD-JsonTests-" + [guid]::NewGuid().ToString())

New-Item `
    -ItemType Directory `
    -Path $TempDirectory `
    -ErrorAction Stop |
    Out-Null

try {

    # ==========================================
    # 1. Legacy JSON fixture
    # ==========================================

    $LegacyPath = Join-Path $TempDirectory 'legacy-v0.6.json'

    Write-JsonTestFile `
        -Diagnostic $LegacyDiagnostic `
        -Path $LegacyPath

    $LegacyJson = Get-Content `
        -Raw `
        -LiteralPath $LegacyPath `
        -Encoding UTF8

    Assert-JsonTest `
        'Legacy JSON file exists' `
        $true `
        (Test-Path -LiteralPath $LegacyPath -PathType Leaf)

    Assert-JsonNotContains `
        'Legacy JSON has no MessageKey' `
        $LegacyJson `
        '"MessageKey"'

    Assert-JsonNotContains `
        'Legacy JSON has no MessageArguments' `
        $LegacyJson `
        '"MessageArguments"'

    Assert-JsonNotContains `
        'Legacy JSON has no TargetKey' `
        $LegacyJson `
        '"TargetKey"'


    # ==========================================
    # 2. Legacy import
    # ==========================================

    $LegacyFrench = Invoke-JsonTestImport $LegacyPath $French
    $LegacyEnglish = Invoke-JsonTestImport $LegacyPath $English

    foreach ($Report in @(
        @{ Language = 'FR'; Diagnostic = $LegacyFrench }
        @{ Language = 'EN'; Diagnostic = $LegacyEnglish }
    )) {
        $Language = $Report.Language
        $Imported = $Report.Diagnostic

        Assert-JsonTest `
            "$Language legacy import object" `
            $true `
            ($Imported -is [PSCustomObject])

        Assert-JsonTest `
            "$Language legacy computer name" `
            'DEMO-PC-01' `
            $Imported.System.ComputerName

        Assert-JsonTest `
            "$Language legacy memory percentage" `
            85.5 `
            ([double]$Imported.Hardware.UsedMemoryPercentage)

        Assert-JsonTest `
            "$Language legacy status" `
            'Warning' `
            $Imported.Analysis.Memory[0].Status

        Assert-JsonTest `
            "$Language legacy target" `
            'Mémoire vive' `
            $Imported.Analysis.Memory[0].Target

        Assert-JsonTest `
            "$Language legacy message" `
            'Utilisation élevée de la mémoire vive' `
            $Imported.Analysis.Memory[0].Message

        Assert-JsonTest `
            "$Language legacy unit" `
            '%' `
            $Imported.Analysis.Memory[0].Unit

        Assert-JsonTest `
            "$Language legacy MessageKey absent" `
            $false `
            ('MessageKey' -in $Imported.Analysis.Memory[0].PSObject.Properties.Name)

        Assert-JsonTest `
            "$Language legacy MessageArguments absent" `
            $false `
            ('MessageArguments' -in $Imported.Analysis.Memory[0].PSObject.Properties.Name)

        Assert-JsonTest `
            "$Language legacy TargetKey absent" `
            $false `
            ('TargetKey' -in $Imported.Analysis.Memory[0].PSObject.Properties.Name)

        Assert-JsonTest `
            "$Language legacy summary total" `
            6 `
            ([int]$Imported.Summary.Total)

        Assert-JsonTest `
            "$Language legacy summary warnings" `
            2 `
            ([int]$Imported.Summary.Warning)
    }


    # ==========================================
    # 3. Restored data types
    # ==========================================

    foreach ($Report in @(
        @{ Language = 'FR'; Diagnostic = $LegacyFrench }
        @{ Language = 'EN'; Diagnostic = $LegacyEnglish }
    )) {
        $Language = $Report.Language
        $Imported = $Report.Diagnostic

        Assert-JsonTest `
            "$Language Duration type" `
            $true `
            ($Imported.Duration -is [timespan])

        Assert-JsonTest `
            "$Language UpTime type" `
            $true `
            ($Imported.System.UpTime -is [timespan])

        Assert-JsonTest `
            "$Language Duration value" `
            ([timespan]::FromSeconds(5)) `
            $Imported.Duration

        Assert-JsonTest `
            "$Language UpTime value" `
            ([timespan]::FromHours(26)) `
            $Imported.System.UpTime

        Assert-JsonTest `
            "$Language StartedAt type" `
            $true `
            ($Imported.StartedAt -is [datetime])

        Assert-JsonTest `
            "$Language FinishedAt type" `
            $true `
            ($Imported.FinishedAt -is [datetime])

        Assert-JsonTest `
            "$Language LastBootTime type" `
            $true `
            ($Imported.System.LastBootTime -is [datetime])

        Assert-JsonTest `
            "$Language EventLogs StartTime type" `
            $true `
            ($Imported.EventLogs.StartTime -is [datetime])

        Assert-JsonTest `
            "$Language EventTimeCreation type" `
            $true `
            ($Imported.EventLogs.Events[0].EventTimeCreation -is [datetime])

        Assert-JsonTest `
            "$Language StartedAt value" `
            $LegacyDiagnostic.StartedAt `
            $Imported.StartedAt

        Assert-JsonTest `
            "$Language FinishedAt value" `
            $LegacyDiagnostic.FinishedAt `
            $Imported.FinishedAt

        Assert-JsonTest `
            "$Language LastBootTime value" `
            $LegacyDiagnostic.System.LastBootTime `
            $Imported.System.LastBootTime

        Assert-JsonTest `
            "$Language EventLogs StartTime value" `
            $LegacyDiagnostic.EventLogs.StartTime `
            $Imported.EventLogs.StartTime

        Assert-JsonTest `
            "$Language EventTimeCreation value" `
            $LegacyDiagnostic.EventLogs.Events[0].EventTimeCreation `
            $Imported.EventLogs.Events[0].EventTimeCreation
    }


    # ==========================================
    # 4. Legacy text reports
    # ==========================================

    $FrenchText = Invoke-JsonTestTextReport $LegacyFrench $French
    $EnglishText = Invoke-JsonTestTextReport $LegacyEnglish $English

    Assert-JsonTest `
        'Legacy FR text report type' `
        $true `
        ($FrenchText -is [string])

    Assert-JsonTest `
        'Legacy EN text report type' `
        $true `
        ($EnglishText -is [string])

    Assert-JsonContains `
        'Legacy FR text title' `
        $FrenchText `
        'RAPPORT DE DIAGNOSTIC'

    Assert-JsonContains `
        'Legacy EN text title' `
        $EnglishText `
        'DIAGNOSTIC REPORT'

    Assert-JsonContains `
        'Legacy FR text original message' `
        $FrenchText `
        'Utilisation élevée de la mémoire vive'

    Assert-JsonContains `
        'Legacy EN text original message' `
        $EnglishText `
        'Utilisation élevée de la mémoire vive'

    Assert-JsonContains `
        'Legacy FR text original target' `
        $FrenchText `
        'Mémoire vive'

    Assert-JsonContains `
        'Legacy EN text original target' `
        $EnglishText `
        'Mémoire vive'

    Assert-JsonContains `
        'Legacy FR text localized percentage' `
        $FrenchText `
        '85,5 %'

    Assert-JsonContains `
        'Legacy EN text localized percentage' `
        $EnglishText `
        '85.5 %'

    Assert-JsonContains `
        'Legacy FR text localized duration' `
        $FrenchText `
        '5 secondes'

    Assert-JsonContains `
        'Legacy EN text localized duration' `
        $EnglishText `
        '5 seconds'


    # ==========================================
    # 5. Legacy HTML reports
    # ==========================================

    $FrenchHtml = Invoke-JsonTestHtmlReport $LegacyFrench $French
    $EnglishHtml = Invoke-JsonTestHtmlReport $LegacyEnglish $English

    Assert-JsonTest `
        'Legacy FR HTML report type' `
        $true `
        ($FrenchHtml -is [string])

    Assert-JsonTest `
        'Legacy EN HTML report type' `
        $true `
        ($EnglishHtml -is [string])

    Assert-JsonContains `
        'Legacy FR HTML language' `
        $FrenchHtml `
        'lang="fr-FR"'

    Assert-JsonContains `
        'Legacy EN HTML language' `
        $EnglishHtml `
        'lang="en-US"'

    $EncodedLegacyMessage = Get-JsonHtmlEncodedText `
        'Utilisation élevée de la mémoire vive'

    $EncodedLegacyTarget = Get-JsonHtmlEncodedText `
        'Mémoire vive'

    $EncodedEventMessage = Get-JsonHtmlEncodedText `
        'Ancien événement Windows fictif'

    Assert-JsonContains `
        'Legacy FR HTML original message' `
        $FrenchHtml `
        $EncodedLegacyMessage

    Assert-JsonContains `
        'Legacy EN HTML original message' `
        $EnglishHtml `
        $EncodedLegacyMessage

    Assert-JsonContains `
        'Legacy FR HTML original target' `
        $FrenchHtml `
        $EncodedLegacyTarget

    Assert-JsonContains `
        'Legacy EN HTML original target' `
        $EnglishHtml `
        $EncodedLegacyTarget

    Assert-JsonContains `
        'Legacy FR HTML original event message' `
        $FrenchHtml `
        $EncodedEventMessage

    Assert-JsonContains `
        'Legacy EN HTML original event message' `
        $EnglishHtml `
        $EncodedEventMessage

    Assert-JsonContains `
        'Legacy FR HTML percentage' `
        $FrenchHtml `
        '85,5 %'

    Assert-JsonContains `
        'Legacy EN HTML percentage' `
        $EnglishHtml `
        '85.5 %'

    Assert-JsonTest `
        'Legacy FR HTML unresolved placeholders' `
        $false `
        ($FrenchHtml -match '\{\{[^{}]+\}\}')

    Assert-JsonTest `
        'Legacy EN HTML unresolved placeholders' `
        $false `
        ($EnglishHtml -match '\{\{[^{}]+\}\}')


    # ==========================================
    # 6. New JSON export and import
    # ==========================================

    foreach ($Localization in @($French, $English)) {
        $Language = $Localization.Language

        $ExportPath = Join-Path `
            $TempDirectory `
            "localized-[$Language].json"

        $ExportOutput = Invoke-JsonTestExport `
            -Diagnostic $LocalizedDiagnostic `
            -Path $ExportPath `
            -Localization $Localization 6>&1

        Assert-JsonTest `
            "$Language exported JSON exists" `
            $true `
            (Test-Path -LiteralPath $ExportPath -PathType Leaf)

        $SuccessMessage = Get-JsonTestTranslation `
            'JsonReport.Export.SaveSucceeded' `
            $Localization

        Assert-JsonContains `
            "$Language export success message" `
            ($ExportOutput | Out-String) `
            $SuccessMessage

        $ExportedJson = Get-Content `
            -Raw `
            -Encoding UTF8 `
            -LiteralPath $ExportPath

        Assert-JsonContains `
            "$Language exported MessageKey" `
            $ExportedJson `
            '"MessageKey"'

        Assert-JsonContains `
            "$Language exported MessageArguments" `
            $ExportedJson `
            '"MessageArguments"'

        Assert-JsonContains `
            "$Language exported TargetKey" `
            $ExportedJson `
            '"TargetKey"'

        $Imported = Invoke-JsonTestImport `
            $ExportPath `
            $Localization

        $Result = $Imported.Analysis.Memory[0]

        Assert-JsonTest `
            "$Language imported MessageKey" `
            'Rules.Hardware.Memory.HighUsage' `
            $Result.MessageKey

        Assert-JsonTest `
            "$Language imported MessageArguments count" `
            1 `
            @($Result.MessageArguments).Count

        Assert-JsonTest `
            "$Language imported MessageArguments value" `
            85.5 `
            ([double]$Result.MessageArguments[0])

        Assert-JsonTest `
            "$Language imported original status" `
            'Warning' `
            $Result.Status

        Assert-JsonTest `
            "$Language imported original message" `
            'Utilisation élevée de la mémoire vive' `
            $Result.Message

        Assert-JsonTest `
            "$Language imported original target" `
            'Mémoire vive' `
            $Result.Target

        Assert-JsonTest `
            "$Language imported original value" `
            85.5 `
            ([double]$Result.Value)

        Assert-JsonTest `
            "$Language imported original unit" `
            '%' `
            $Result.Unit

        Assert-JsonTest `
            "$Language imported Duration" `
            ([timespan]::FromSeconds(5)) `
            $Imported.Duration

        Assert-JsonTest `
            "$Language imported UpTime" `
            ([timespan]::FromHours(26)) `
            $Imported.System.UpTime

        $ExpectedMessage = Get-SDLocalizedString `
            -Key 'Rules.Hardware.Memory.HighUsage' `
            -Arguments @(85.5) `
            -Localization $Localization

        $Text = Invoke-JsonTestTextReport `
            $Imported `
            $Localization

        $Html = Invoke-JsonTestHtmlReport `
            $Imported `
            $Localization

        Assert-JsonContains `
            "$Language imported localized text message" `
            $Text `
            $ExpectedMessage

        Assert-JsonContains `
            "$Language imported localized HTML message" `
            $Html `
            (Get-JsonHtmlEncodedText $ExpectedMessage)
    }


    # ==========================================
    # 7. Language-independent JSON data
    # ==========================================

    $FrenchExportPath = Join-Path `
        $TempDirectory `
        'localized-[fr-FR].json'

    $EnglishExportPath = Join-Path `
        $TempDirectory `
        'localized-[en-US].json'

    $FrenchJson = Get-Content `
        -Raw `
        -Encoding UTF8 `
        -LiteralPath $FrenchExportPath

    $EnglishJson = Get-Content `
        -Raw `
        -Encoding UTF8 `
        -LiteralPath $EnglishExportPath

    Assert-JsonTest `
        'JSON content independent of export language' `
        $FrenchJson `
        $EnglishJson

    $FrenchExportEnglishImport = Invoke-JsonTestImport `
        $FrenchExportPath `
        $English

    $EnglishExportFrenchImport = Invoke-JsonTestImport `
        $EnglishExportPath `
        $French

    Assert-JsonTest `
        'Cross-language import FR to EN' `
        'Rules.Hardware.Memory.HighUsage' `
        $FrenchExportEnglishImport.Analysis.Memory[0].MessageKey

    Assert-JsonTest `
        'Cross-language import EN to FR' `
        'Rules.Hardware.Memory.HighUsage' `
        $EnglishExportFrenchImport.Analysis.Memory[0].MessageKey


    # ==========================================
    # 8. Legacy JSON re-export
    # ==========================================

    $LegacyReexportPath = Join-Path `
        $TempDirectory `
        'legacy-reexport.json'

    Invoke-JsonTestExport `
        -Diagnostic $LegacyEnglish `
        -Path $LegacyReexportPath `
        -Localization $English |
        Out-Null

    $ReimportedLegacy = Invoke-JsonTestImport `
        $LegacyReexportPath `
        $French

    Assert-JsonTest `
        'Legacy re-export original message' `
        $LegacyDiagnostic.Analysis.Memory[0].Message `
        $ReimportedLegacy.Analysis.Memory[0].Message

    Assert-JsonTest `
        'Legacy re-export original target' `
        $LegacyDiagnostic.Analysis.Memory[0].Target `
        $ReimportedLegacy.Analysis.Memory[0].Target

    Assert-JsonTest `
        'Legacy re-export no artificial MessageKey' `
        $false `
        ('MessageKey' -in $ReimportedLegacy.Analysis.Memory[0].PSObject.Properties.Name)

    Assert-JsonTest `
        'Legacy re-export Duration' `
        $LegacyDiagnostic.Duration `
        $ReimportedLegacy.Duration

    Assert-JsonTest `
        'Legacy re-export UpTime' `
        $LegacyDiagnostic.System.UpTime `
        $ReimportedLegacy.System.UpTime


    # ==========================================
    # 9. Null and zero TimeSpan values
    # ==========================================

    $NullDiagnostic = New-LegacyJsonDiagnostic

    $NullDiagnostic.Duration = $null
    $NullDiagnostic.System.UpTime = $null

    $NullPath = Join-Path $TempDirectory 'null-timespans.json'

    Write-JsonTestFile $NullDiagnostic $NullPath

    $ImportedNull = Invoke-JsonTestImport $NullPath $French

    Assert-JsonTest `
        'Null Duration preserved' `
        $true `
        ($null -eq $ImportedNull.Duration)

    Assert-JsonTest `
        'Null UpTime preserved' `
        $true `
        ($null -eq $ImportedNull.System.UpTime)

    $ZeroDiagnostic = New-LegacyJsonDiagnostic

    $ZeroDiagnostic.Duration = [timespan]::Zero
    $ZeroDiagnostic.System.UpTime = [timespan]::Zero

    $ZeroPath = Join-Path $TempDirectory 'zero-timespans.json'

    Write-JsonTestFile $ZeroDiagnostic $ZeroPath

    $ImportedZero = Invoke-JsonTestImport $ZeroPath $English

    Assert-JsonTest `
        'Zero Duration restored' `
        ([timespan]::Zero) `
        $ImportedZero.Duration

    Assert-JsonTest `
        'Zero UpTime restored' `
        ([timespan]::Zero) `
        $ImportedZero.System.UpTime


    # ==========================================
    # 10. Empty collections
    # ==========================================

    $EmptyDiagnostic = New-LegacyJsonDiagnostic

    $EmptyDiagnostic.Hardware.Volumes = @()
    $EmptyDiagnostic.Network.Adapters = @()
    $EmptyDiagnostic.Services.Services = @()
    $EmptyDiagnostic.EventLogs.Events = @()
    $EmptyDiagnostic.Connectivity.Gateway = @()

    foreach ($Property in $EmptyDiagnostic.Analysis.PSObject.Properties) {
        $Property.Value = @()
    }

    foreach ($Property in $EmptyDiagnostic.Summary.PSObject.Properties) {
        $Property.Value = 0
    }

    $EmptyPath = Join-Path $TempDirectory 'empty-collections.json'

    Write-JsonTestFile $EmptyDiagnostic $EmptyPath

    $ImportedEmpty = Invoke-JsonTestImport $EmptyPath $English

    Assert-JsonTest `
        'Empty storage collection' `
        0 `
        @($ImportedEmpty.Hardware.Volumes).Count

    Assert-JsonTest `
        'Empty network collection' `
        0 `
        @($ImportedEmpty.Network.Adapters).Count

    Assert-JsonTest `
        'Empty services collection' `
        0 `
        @($ImportedEmpty.Services.Services).Count

    Assert-JsonTest `
        'Empty events collection' `
        0 `
        @($ImportedEmpty.EventLogs.Events).Count

    Assert-JsonTest `
        'Empty gateway collection' `
        0 `
        @($ImportedEmpty.Connectivity.Gateway).Count

    foreach ($Property in $ImportedEmpty.Analysis.PSObject.Properties) {
        Assert-JsonTest `
            "Empty analysis $($Property.Name)" `
            0 `
            @($Property.Value).Count
    }

    $EmptyHtml = Invoke-JsonTestHtmlReport $ImportedEmpty $English

    Assert-JsonContains `
        'Imported empty HTML storage message' `
        $EmptyHtml `
        'No storage volumes available.'

    Assert-JsonContains `
        'Imported empty HTML analysis message' `
        $EmptyHtml `
        'No analysis results available.'


    # ==========================================
    # 11. Invalid JSON fixtures
    # ==========================================

    $MalformedPath = Join-Path $TempDirectory 'malformed.json'

    Set-Content `
        -LiteralPath $MalformedPath `
        -Value '{"System": invalid}' `
        -Encoding UTF8

    $EmptyObjectPath = Join-Path $TempDirectory 'empty-object.json'

    Set-Content `
        -LiteralPath $EmptyObjectPath `
        -Value '{}' `
        -Encoding UTF8

    $ScalarPath = Join-Path $TempDirectory 'scalar.json'

    Set-Content `
        -LiteralPath $ScalarPath `
        -Value '42' `
        -Encoding UTF8

    $NullObjectPath = Join-Path $TempDirectory 'null-object.json'

    Set-Content `
        -LiteralPath $NullObjectPath `
        -Value 'null' `
        -Encoding UTF8

    $MissingPropertyDiagnostic = New-LegacyJsonDiagnostic

    $MissingPropertyDiagnostic.PSObject.Properties.Remove(
        'Analysis'
    )

    $MissingPropertyPath = Join-Path `
        $TempDirectory `
        'missing-property.json'

    Write-JsonTestFile `
        $MissingPropertyDiagnostic `
        $MissingPropertyPath

    $InvalidDurationDiagnostic = New-LegacyJsonDiagnostic

    $InvalidDurationDiagnostic.Duration = [PSCustomObject]@{
        InvalidProperty = 123
    }

    $InvalidDurationPath = Join-Path `
        $TempDirectory `
        'invalid-duration.json'

    Write-JsonTestFile `
        $InvalidDurationDiagnostic `
        $InvalidDurationPath

    $InvalidUpTimeDiagnostic = New-LegacyJsonDiagnostic

    $InvalidUpTimeDiagnostic.System.UpTime = [PSCustomObject]@{
        Ticks = 'invalid-ticks'
    }

    $InvalidUpTimePath = Join-Path `
        $TempDirectory `
        'invalid-uptime.json'

    Write-JsonTestFile `
        $InvalidUpTimeDiagnostic `
        $InvalidUpTimePath


    # ==========================================
    # 12. Localized import errors
    # ==========================================

    $MissingFilePath = Join-Path `
        $TempDirectory `
        'nonexistent.json'

    foreach ($Localization in @($French, $English)) {
        $Language = $Localization.Language

        $ReadError = Get-JsonTestTranslation `
            'JsonReport.Import.ReadFailed' `
            $Localization

        Assert-JsonException `
            "$Language missing file" `
            {
                Invoke-JsonTestImport `
                    $MissingFilePath `
                    $Localization
            } `
            $ReadError

        $DeserializationError = Get-JsonTestTranslation `
            'JsonReport.Import.DeserializationFailed' `
            $Localization

        Assert-JsonException `
            "$Language malformed JSON" `
            {
                Invoke-JsonTestImport `
                    $MalformedPath `
                    $Localization
            } `
            $DeserializationError

        $StructureError = Get-JsonTestTranslation `
            'JsonReport.Import.InvalidStructure' `
            $Localization

        Assert-JsonException `
            "$Language empty object" `
            {
                Invoke-JsonTestImport `
                    $EmptyObjectPath `
                    $Localization
            } `
            $StructureError

        Assert-JsonException `
            "$Language scalar JSON" `
            {
                Invoke-JsonTestImport `
                    $ScalarPath `
                    $Localization
            } `
            $StructureError

        Assert-JsonException `
            "$Language null JSON" `
            {
                Invoke-JsonTestImport `
                    $NullObjectPath `
                    $Localization
            } `
            $StructureError

        Assert-JsonException `
            "$Language missing required property" `
            {
                Invoke-JsonTestImport `
                    $MissingPropertyPath `
                    $Localization
            } `
            "${StructureError} : Analysis"

        $RestorationError = Get-JsonTestTranslation `
            'JsonReport.Import.RestorationFailed' `
            $Localization

        Assert-JsonException `
            "$Language invalid Duration" `
            {
                Invoke-JsonTestImport `
                    $InvalidDurationPath `
                    $Localization
            } `
            $RestorationError

        Assert-JsonException `
            "$Language invalid UpTime" `
            {
                Invoke-JsonTestImport `
                    $InvalidUpTimePath `
                    $Localization
            } `
            $RestorationError
    }


    # ==========================================
    # 13. Localized export errors
    # ==========================================

    $InvalidExportPath = Join-Path `
        $TempDirectory `
        'missing-directory\report.json'

    foreach ($Localization in @($French, $English)) {
        $Language = $Localization.Language

        $SaveError = Get-JsonTestTranslation `
            'JsonReport.Export.SaveFailed' `
            $Localization

        Assert-JsonException `
            "$Language invalid export path" `
            {
                Invoke-JsonTestExport `
                    $LocalizedDiagnostic `
                    $InvalidExportPath `
                    $Localization
            } `
            $SaveError

        Get-JsonTestTranslation `
            'JsonReport.Export.ConversionFailed' `
            $Localization |
            Out-Null

        Get-JsonTestTranslation `
            'JsonReport.Export.EmptyContent' `
            $Localization |
            Out-Null
    }


    # ==========================================
    # 14. Original diagnostic preservation
    # ==========================================

    Assert-JsonTest `
        'Original legacy message preserved' `
        'Utilisation élevée de la mémoire vive' `
        $LegacyDiagnostic.Analysis.Memory[0].Message

    Assert-JsonTest `
        'Original legacy target preserved' `
        'Mémoire vive' `
        $LegacyDiagnostic.Analysis.Memory[0].Target

    Assert-JsonTest `
        'Original legacy status preserved' `
        'Warning' `
        $LegacyDiagnostic.Analysis.Memory[0].Status

    Assert-JsonTest `
        'Original legacy Duration preserved' `
        ([timespan]::FromSeconds(5)) `
        $LegacyDiagnostic.Duration

    Assert-JsonTest `
        'Original legacy UpTime preserved' `
        ([timespan]::FromHours(26)) `
        $LegacyDiagnostic.System.UpTime

    Assert-JsonTest `
        'Original localized MessageKey preserved' `
        'Rules.Hardware.Memory.HighUsage' `
        $LocalizedDiagnostic.Analysis.Memory[0].MessageKey

    Assert-JsonTest `
        'Original localized message preserved' `
        'Utilisation élevée de la mémoire vive' `
        $LocalizedDiagnostic.Analysis.Memory[0].Message

    Assert-JsonTest `
        'Original localized MessageArguments preserved' `
        85.5 `
        ([double]$LocalizedDiagnostic.Analysis.Memory[0].MessageArguments[0])

    Assert-JsonTest `
        'Original localized status preserved' `
        'Warning' `
        $LocalizedDiagnostic.Analysis.Memory[0].Status

    Assert-JsonTest `
        'Original localized value preserved' `
        85.5 `
        ([double]$LocalizedDiagnostic.Analysis.Memory[0].Value)

}
finally {
    Remove-Item `
        -LiteralPath $TempDirectory `
        -Recurse `
        -Force `
        -ErrorAction SilentlyContinue
}


# ==========================================
# Final results
# ==========================================

Write-Host ''
Write-Host '========================================'
Write-Host 'JSON LOCALIZATION TEST RESULTS'
Write-Host '========================================'

$PassedCount = $script:TotalCount - $script:FailedCount

Write-Host "Total:  $script:TotalCount"
Write-Host "Passed: $PassedCount" -ForegroundColor Green

if ($script:FailedCount -gt 0) {
    Write-Host "Failed: $script:FailedCount" -ForegroundColor Red

    throw "$script:FailedCount/$script:TotalCount JSON localization tests failed."
}

Write-Host 'Failed: 0' -ForegroundColor Green

Write-Host `
    "All $script:TotalCount JSON localization tests passed." `
    -ForegroundColor Green