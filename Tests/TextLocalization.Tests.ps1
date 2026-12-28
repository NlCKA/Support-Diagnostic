$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot

. "$PSScriptRoot\TestHelpers.ps1"
. "$Root\Localization\Localization.ps1"
. "$Root\Output\Formatting.ps1"
. "$Root\Reports\TextFormatting.ps1"
. "$Root\Reports\Text.ps1"

$French = Get-SDLocalization -Language "fr-FR"
$English = Get-SDLocalization -Language "en-US"

$Diagnostic = [PSCustomObject]@{
    StartedAt = [datetime]::new(2026, 12, 23, 15, 30, 45)
    Duration = [timespan]::FromSeconds(5)

    System = [PSCustomObject]@{
        ComputerName = "DEMO-PC-01"
        WindowsName = "Windows 11 Pro"
        Model = "DEMO-MODEL"
        Architecture = "64-bit"
        WindowsBuild = "26100"
        UpTime = [timespan]::new(2, 4, 15, 0)
    }

    Hardware = [PSCustomObject]@{
        ProcessorName = "DEMO-CPU"
        TotalMemory = 16.0
        UsedMemory = 13.68
        UsedMemoryPercentage = 85.5

        Volumes = @(
            [PSCustomObject]@{
                VolumeLetter = "C"
                VolumeRemainingSize = 125.5
                VolumeTotalSize = 500.0
                VolumeFreeSpacePercent = 25.1
            }
        )
    }

    Network = [PSCustomObject]@{
        Adapters = @(
            [PSCustomObject]@{
                InterfaceName = "DEMO-ETHERNET"
                InterfaceStatus = "Up"
                InterfaceIPV4Address = "192.0.2.10"
                InterfaceDefaultGateway = "192.0.2.1"
            }
            [PSCustomObject]@{
                InterfaceName = "DEMO-INACTIVE"
                InterfaceStatus = "Disconnected"
                InterfaceIPV4Address = $null
                InterfaceDefaultGateway = $null
            }
        )
    }

    Connectivity = [PSCustomObject]@{
        Internet = [PSCustomObject]@{
            Reachable = $true
        }
        DNS = [PSCustomObject]@{
            ResolutionSucceeded = $true
        }
    }

    Summary = [PSCustomObject]@{
        Total = 6
        OK = 1
        Warning = 1
        Error = 1
        Unknown = 1
        Skipped = 1
        Info = 1
    }

    Analysis = [PSCustomObject]@{
        Memory = @(
            [PSCustomObject]@{
                ID = "MEMORY_USED"
                Status = "Warning"
                Target = "RAM"
                MessageKey = "Rules.Hardware.Memory.HighUsage"
                MessageArguments = @(85.5)
                Value = 85.5
                Unit = "%"
            }
        )

        Storage = @(
            [PSCustomObject]@{
                ID = "DEMO_STORAGE"
                Status = "Error"
                Target = "DEMO-VOLUME"
                Message = "DEMO-STORAGE-ERROR"
                Value = 5.5
                Unit = "%"
            }
        )

        Network = @(
            [PSCustomObject]@{
                ID = "DEMO_NETWORK"
                Status = "Skipped"
                Target = "DEMO-NETWORK"
                Message = "DEMO-SKIPPED-MESSAGE"
            }
        )

        Services = @(
            [PSCustomObject]@{
                ID = "DEMO_SERVICE"
                Status = "Unknown"
                Target = "DEMO-SERVICE"
                Message = "DEMO-UNKNOWN-MESSAGE"
                Value = $null
            }
        )

        Event = @(
            [PSCustomObject]@{
                ID = "DEMO_EVENT"
                Status = "Info"
                Target = "DEMO-EVENT"
                Message = "DEMO-INFO-MESSAGE"
            }
        )

        Connectivity = @(
            [PSCustomObject]@{
                ID = "DEMO_CONNECTIVITY"
                Status = "OK"
                Target = "DEMO-DNS"
                Message = "DEMO-OK-MESSAGE"
                Value = 12.5
                Unit = "ms"
            }
        )
    }
}

$OriginalDiagnostic = ConvertTo-Json -InputObject $Diagnostic -Depth 20

$FrenchReport = Format-SDTextReport `
    -Diagnostic $Diagnostic `
    -Localization $French

$EnglishReport = Format-SDTextReport `
    -Diagnostic $Diagnostic `
    -Localization $English

$script:TotalCount = 0
$script:FailedCount = 0

function Assert-TextContains {
    param (
        [string]$Name,
        [string]$Text,
        [string]$Expected
    )

    $script:TotalCount++

    $Passed = Assert-SDTestResult `
        -TestName $Name `
        -ExpectedResult $true `
        -ActualResult ($Text.Contains($Expected))

    if (-not $Passed) {
        $script:FailedCount++
    }
}

function Assert-TextNotContains {
    param (
        [string]$Name,
        [string]$Text,
        [string]$Unexpected
    )

    $script:TotalCount++

    $Passed = Assert-SDTestResult `
        -TestName $Name `
        -ExpectedResult $false `
        -ActualResult ($Text.Contains($Unexpected))

    if (-not $Passed) {
        $script:FailedCount++
    }
}

function Assert-TextEqual {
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

# --------------------------------------------------
# Report sections
# --------------------------------------------------

$FrenchSections = @(
    "RAPPORT DE DIAGNOSTIC"
    "Synthèse"
    "POINTS D'ATTENTION"
    "INFORMATIONS TECHNIQUES"
    "[Système]"
    "[Matériel]"
    "[Stockage]"
    "[Réseau]"
)

$EnglishSections = @(
    "DIAGNOSTIC REPORT"
    "Summary"
    "ATTENTION POINTS"
    "TECHNICAL INFORMATION"
    "[System]"
    "[Hardware]"
    "[Storage]"
    "[Network]"
)

foreach ($Section in $FrenchSections) {
    Assert-TextContains "FR section: $Section" $FrenchReport $Section
}

foreach ($Section in $EnglishSections) {
    Assert-TextContains "EN section: $Section" $EnglishReport $Section
}

# --------------------------------------------------
# Report labels
# --------------------------------------------------

$FrenchLabels = @(
    "Poste"
    "Date"
    "Système"
    "Durée du diagnostic"
    "Modèle"
    "Architecture"
    "Build Windows"
    "Temps de fonctionnement"
    "Processeur"
    "Mémoire totale"
    "Mémoire utilisée"
    "Interface active"
    "Adresse IPv4"
    "Passerelle"
    "Connectivité Internet"
    "Résolution DNS"
)

$EnglishLabels = @(
    "Computer"
    "Date"
    "Operating system"
    "Diagnostic duration"
    "Model"
    "Architecture"
    "Windows build"
    "Uptime"
    "Processor"
    "Total memory"
    "Used memory"
    "Active interface"
    "IPv4 address"
    "Gateway"
    "Internet connectivity"
    "DNS resolution"
)

foreach ($Label in $FrenchLabels) {
    Assert-TextContains "FR label: $Label" $FrenchReport $Label
}

foreach ($Label in $EnglishLabels) {
    Assert-TextContains "EN label: $Label" $EnglishReport $Label
}

# --------------------------------------------------
# Summary
# --------------------------------------------------

$FrenchSummary = [ordered]@{
    "Total des contrôles" = 6
    "Résultats conformes" = 1
    "Avertissements" = 1
    "Erreurs critiques" = 1
    "Résultats indéterminés" = 1
    "Contrôles ignorés" = 1
    "Informations" = 1
}

$EnglishSummary = [ordered]@{
    "Total checks" = 6
    "Successful checks" = 1
    "Warnings" = 1
    "Critical errors" = 1
    "Unknown results" = 1
    "Skipped checks" = 1
    "Information" = 1
}

foreach ($Label in $FrenchSummary.Keys) {
    $Expected = "{0,-24} : {1}" -f $Label, $FrenchSummary[$Label]
    Assert-TextContains "FR summary: $Label" $FrenchReport $Expected
}

foreach ($Label in $EnglishSummary.Keys) {
    $Expected = "{0,-24} : {1}" -f $Label, $EnglishSummary[$Label]
    Assert-TextContains "EN summary: $Label" $EnglishReport $Expected
}

# --------------------------------------------------
# Localized values
# --------------------------------------------------

Assert-TextContains "FR duration" $FrenchReport "5 secondes"
Assert-TextContains "EN duration" $EnglishReport "5 seconds"

Assert-TextContains "FR uptime" $FrenchReport "2 jours, 4 heures, 15 minutes"
Assert-TextContains "EN uptime" $EnglishReport "2 days, 4 hours, 15 minutes"

Assert-TextContains "FR memory usage" $FrenchReport "13,68 GiB (85,5 %)"
Assert-TextContains "EN memory usage" $EnglishReport "13.68 GiB (85.5 %)"

Assert-TextContains "FR storage" $FrenchReport "125,5 GiB disponibles / 500 GiB (25,1 %)"
Assert-TextContains "EN storage" $EnglishReport "125.5 GiB available / 500 GiB (25.1 %)"

$FrenchCulture = [System.Globalization.CultureInfo]::GetCultureInfo("fr-FR")
$EnglishCulture = [System.Globalization.CultureInfo]::GetCultureInfo("en-US")

Assert-TextContains "FR date" $FrenchReport ($Diagnostic.StartedAt.ToString("G", $FrenchCulture))
Assert-TextContains "EN date" $EnglishReport ($Diagnostic.StartedAt.ToString("G", $EnglishCulture))

# --------------------------------------------------
# Attention points
# --------------------------------------------------

Assert-TextContains "FR warning status" $FrenchReport "[Avertissement] RAM"
Assert-TextContains "EN warning status" $EnglishReport "[Warning] RAM"

Assert-TextContains "FR error status" $FrenchReport "[Erreur] DEMO-VOLUME"
Assert-TextContains "EN error status" $EnglishReport "[Error] DEMO-VOLUME"

Assert-TextContains "FR unknown status" $FrenchReport "[Indéterminé] DEMO-SERVICE"
Assert-TextContains "EN unknown status" $EnglishReport "[Unknown] DEMO-SERVICE"

$FrenchMemoryMessage = Get-SDLocalizedString `
    -Key "Rules.Hardware.Memory.HighUsage" `
    -Arguments @(85.5) `
    -Localization $French

$EnglishMemoryMessage = Get-SDLocalizedString `
    -Key "Rules.Hardware.Memory.HighUsage" `
    -Arguments @(85.5) `
    -Localization $English

Assert-TextContains "FR memory message" $FrenchReport $FrenchMemoryMessage
Assert-TextContains "EN memory message" $EnglishReport $EnglishMemoryMessage

Assert-TextContains "FR legacy message" $FrenchReport "DEMO-STORAGE-ERROR (5,5 %)"
Assert-TextContains "EN legacy message" $EnglishReport "DEMO-STORAGE-ERROR (5.5 %)"

Assert-TextContains "FR missing value" $FrenchReport "DEMO-UNKNOWN-MESSAGE"
Assert-TextContains "EN missing value" $EnglishReport "DEMO-UNKNOWN-MESSAGE"

Assert-TextNotContains "FR no empty parentheses" $FrenchReport "DEMO-UNKNOWN-MESSAGE (—)"
Assert-TextNotContains "EN no empty parentheses" $EnglishReport "DEMO-UNKNOWN-MESSAGE (—)"

foreach ($Message in @(
    "DEMO-SKIPPED-MESSAGE"
    "DEMO-INFO-MESSAGE"
    "DEMO-OK-MESSAGE"
)) {
    Assert-TextNotContains "FR filtered: $Message" $FrenchReport $Message
    Assert-TextNotContains "EN filtered: $Message" $EnglishReport $Message
}

# --------------------------------------------------
# Raw data preservation
# --------------------------------------------------

foreach ($Value in @(
    "DEMO-PC-01"
    "DEMO-MODEL"
    "DEMO-CPU"
    "Windows 11 Pro"
    "DEMO-ETHERNET"
    "192.0.2.10"
    "192.0.2.1"
)) {
    Assert-TextContains "FR raw data: $Value" $FrenchReport $Value
    Assert-TextContains "EN raw data: $Value" $EnglishReport $Value
}

Assert-TextNotContains "FR inactive interface" $FrenchReport "DEMO-INACTIVE"
Assert-TextNotContains "EN inactive interface" $EnglishReport "DEMO-INACTIVE"

# --------------------------------------------------
# Connectivity
# --------------------------------------------------

Assert-TextContains "FR internet reachable" $FrenchReport "Destination externe accessible"
Assert-TextContains "EN internet reachable" $EnglishReport "External destination reachable"

Assert-TextContains "FR DNS resolved" $FrenchReport "Résolution réussie"
Assert-TextContains "EN DNS resolved" $EnglishReport "Resolution successful"

# --------------------------------------------------
# Diagnostic immutability
# --------------------------------------------------

$CurrentDiagnostic = ConvertTo-Json -InputObject $Diagnostic -Depth 20

Assert-TextEqual `
    "Diagnostic remains unchanged" `
    $OriginalDiagnostic `
    $CurrentDiagnostic

# --------------------------------------------------
# Empty sections and failed connectivity
# --------------------------------------------------

$Diagnostic.Analysis = [PSCustomObject]@{
    Memory = @()
    Storage = @()
    Network = @()
    Services = @()
    Event = @()
    Connectivity = @()
}

foreach ($Property in $Diagnostic.Summary.PSObject.Properties) {
    $Property.Value = 0
}

$Diagnostic.Hardware.Volumes = @()

$Diagnostic.Network.Adapters = @(
    [PSCustomObject]@{
        InterfaceName = "DEMO-INACTIVE"
        InterfaceStatus = "Disconnected"
    }
)

$Diagnostic.Connectivity.Internet.Reachable = $false
$Diagnostic.Connectivity.DNS.ResolutionSucceeded = $false

$FrenchEmpty = Format-SDTextReport `
    -Diagnostic $Diagnostic `
    -Localization $French

$EnglishEmpty = Format-SDTextReport `
    -Diagnostic $Diagnostic `
    -Localization $English

Assert-TextContains "FR no attention points" $FrenchEmpty "Aucun point d'attention détecté."
Assert-TextContains "EN no attention points" $EnglishEmpty "No issues requiring attention detected."

Assert-TextContains "FR no volumes" $FrenchEmpty "Aucun volume de stockage disponible."
Assert-TextContains "EN no volumes" $EnglishEmpty "No storage volumes available."

Assert-TextContains "FR no active interfaces" $FrenchEmpty "Aucune interface réseau active détectée."
Assert-TextContains "EN no active interfaces" $EnglishEmpty "No active network interfaces detected."

Assert-TextContains "FR internet unreachable" $FrenchEmpty "Aucune réponse ICMP"
Assert-TextContains "EN internet unreachable" $EnglishEmpty "No ICMP response"

Assert-TextContains "FR DNS failure" $FrenchEmpty "Échec de résolution"
Assert-TextContains "EN DNS failure" $EnglishEmpty "Resolution failed"

Assert-TextContains "FR zero summary" $FrenchEmpty ("{0,-24} : 0" -f "Total des contrôles")
Assert-TextContains "EN zero summary" $EnglishEmpty ("{0,-24} : 0" -f "Total checks")

# --------------------------------------------------
# Unavailable connectivity
# --------------------------------------------------

$Diagnostic.Connectivity.Internet.Reachable = $null
$Diagnostic.Connectivity.DNS.ResolutionSucceeded = $null

$FrenchUnavailable = Format-SDTextReport `
    -Diagnostic $Diagnostic `
    -Localization $French

$EnglishUnavailable = Format-SDTextReport `
    -Diagnostic $Diagnostic `
    -Localization $English

Assert-TextEqual "FR unavailable tests" 2 (
    [regex]::Matches($FrenchUnavailable, "Test indisponible").Count
)

Assert-TextEqual "EN unavailable tests" 2 (
    [regex]::Matches($EnglishUnavailable, "Test unavailable").Count
)

# --------------------------------------------------
# Text line formatting
# --------------------------------------------------

Assert-TextEqual "Line alignment" `
    ("{0,-24} : {1}" -f "Computer", "DEMO-PC") `
    (Format-SDTextLine -Label "Computer" -Value "DEMO-PC")

Assert-TextEqual "Custom width" `
    ("{0,-32} : {1}" -f "Gateway", "192.0.2.1") `
    (Format-SDTextLine -Label "Gateway" -Value "192.0.2.1" -Width 32)

Assert-TextEqual "Null value" `
    ("{0,-24} : —" -f "Gateway") `
    (Format-SDTextLine -Label "Gateway" -Value $null)

Assert-TextEqual "Empty value" `
    ("{0,-24} : —" -f "Gateway") `
    (Format-SDTextLine -Label "Gateway" -Value "")

Assert-TextEqual "Whitespace value" `
    ("{0,-24} : —" -f "Gateway") `
    (Format-SDTextLine -Label "Gateway" -Value "   ")

Assert-TextEqual "Zero value" `
    ("{0,-24} : 0" -f "Total") `
    (Format-SDTextLine -Label "Total" -Value 0)

Assert-TextEqual "Boolean false value" `
    ("{0,-24} : False" -f "Enabled") `
    (Format-SDTextLine -Label "Enabled" -Value $false)

# --------------------------------------------------
# Unresolved translation keys
# --------------------------------------------------

foreach ($Report in @(
    $FrenchReport
    $EnglishReport
    $FrenchEmpty
    $EnglishEmpty
    $FrenchUnavailable
    $EnglishUnavailable
)) {
    Assert-TextEqual "No unresolved translation keys" $false (
        $Report -match '(TextReports?|Rules|Status|Units|Common)\.[A-Za-z0-9_.]+'
    )
}

# --------------------------------------------------
# TXT export
# --------------------------------------------------

$TempDirectory = Join-Path `
    ([System.IO.Path]::GetTempPath()) `
    ("SD-TextTests-" + [guid]::NewGuid().ToString("N"))

try {
    New-Item -ItemType Directory -Path $TempDirectory | Out-Null

    $FrenchPath = Join-Path $TempDirectory "report-fr.txt"
    $EnglishPath = Join-Path $TempDirectory "report-en.txt"

    $FrenchOutput = Export-SDTextReport `
        -Diagnostic $Diagnostic `
        -Path $FrenchPath `
        -Localization $French 6>&1

    $EnglishOutput = Export-SDTextReport `
        -Diagnostic $Diagnostic `
        -Path $EnglishPath `
        -Localization $English 6>&1

    Assert-TextEqual "FR exported file exists" $true (
        Test-Path -LiteralPath $FrenchPath -PathType Leaf
    )

    Assert-TextEqual "EN exported file exists" $true (
        Test-Path -LiteralPath $EnglishPath -PathType Leaf
    )

    Assert-TextContains "FR export confirmation" `
        ($FrenchOutput -join "`n") `
        "Rapport TXT enregistré avec succès"

    Assert-TextContains "EN export confirmation" `
        ($EnglishOutput -join "`n") `
        "TXT report saved successfully"

    $FrenchContent = Get-Content `
        -LiteralPath $FrenchPath -Raw -Encoding UTF8

    $EnglishContent = Get-Content `
        -LiteralPath $EnglishPath -Raw -Encoding UTF8

    Assert-TextEqual "FR exported content" `
        ($FrenchUnavailable.TrimEnd()) `
        ($FrenchContent.TrimEnd())

    Assert-TextEqual "EN exported content" `
        ($EnglishUnavailable.TrimEnd()) `
        ($EnglishContent.TrimEnd())

    $InvalidPath = Join-Path $TempDirectory "missing\report.txt"

    $FrenchError = $null
    $EnglishError = $null

    try {
        Export-SDTextReport `
            -Diagnostic $Diagnostic `
            -Path $InvalidPath `
            -Localization $French
    }
    catch {
        $FrenchError = $_.Exception.Message
    }

    try {
        Export-SDTextReport `
            -Diagnostic $Diagnostic `
            -Path $InvalidPath `
            -Localization $English
    }
    catch {
        $EnglishError = $_.Exception.Message
    }

    Assert-TextEqual "FR export error" `
        "Impossible d'enregistrer le rapport TXT" `
        $FrenchError

    Assert-TextEqual "EN export error" `
        "Unable to save the TXT report" `
        $EnglishError
}
finally {
    if (Test-Path -LiteralPath $TempDirectory) {
        Remove-Item -LiteralPath $TempDirectory -Recurse -Force
    }
}

# --------------------------------------------------
# Final result
# --------------------------------------------------

if ($script:FailedCount -gt 0) {
    throw "$script:FailedCount/$script:TotalCount text localization tests failed."
}

Write-Host "All tests passed ($script:TotalCount/$script:TotalCount)" `
    -ForegroundColor Green