
$ErrorActionPreference = "Stop"

. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Localization\Localization.ps1"
. "$PSScriptRoot\..\Output\Formatting.ps1"

$French = Get-SDLocalization -Language "fr-FR"
$English = Get-SDLocalization -Language "en-US"

$FrenchCulture = [cultureinfo]::GetCultureInfo("fr-FR")
$EnglishCulture = [cultureinfo]::GetCultureInfo("en-US")

$MockDate = [datetime]::new(2026, 12, 23, 14, 35, 42)

$Cases = @(

    # Size

    @{
        Name = "Size - French"
        Expected = "15,75 GiB"
        Actual = Format-SDSize -Value 15.75 -Localization $French
    }
    @{
        Name = "Size - English"
        Expected = "15.75 GiB"
        Actual = Format-SDSize -Value 15.75 -Localization $English
    }
    @{
        Name = "Size - Zero"
        Expected = "0 GiB"
        Actual = Format-SDSize -Value 0 -Localization $English
    }
    @{
        Name = "Size - Null"
        Expected = "—"
        Actual = Format-SDSize -Value $null -Localization $English
    }

    # Percentage

    @{
        Name = "Percentage - French"
        Expected = "85,5 %"
        Actual = Format-SDPercentage -Value 85.5 -Localization $French
    }
    @{
        Name = "Percentage - English"
        Expected = "85.5 %"
        Actual = Format-SDPercentage -Value 85.5 -Localization $English
    }
    @{
        Name = "Percentage - Zero"
        Expected = "0 %"
        Actual = Format-SDPercentage -Value 0 -Localization $English
    }
    @{
        Name = "Percentage - Null"
        Expected = "—"
        Actual = Format-SDPercentage -Value $null -Localization $English
    }

    # Latency

    @{
        Name = "Latency - French"
        Expected = "12,35 ms"
        Actual = Format-SDLatency -Value 12.35 -Localization $French
    }
    @{
        Name = "Latency - English"
        Expected = "12.35 ms"
        Actual = Format-SDLatency -Value 12.35 -Localization $English
    }
    @{
        Name = "Latency - Zero"
        Expected = "0 ms"
        Actual = Format-SDLatency -Value 0 -Localization $English
    }
    @{
        Name = "Latency - Null"
        Expected = "—"
        Actual = Format-SDLatency -Value $null -Localization $English
    }

    # DateTime

    @{
        Name = "DateTime - French"
        Expected = $MockDate.ToString("g", $FrenchCulture)
        Actual = Format-SDDateTime -Value $MockDate -Localization $French
    }
    @{
        Name = "DateTime - English"
        Expected = $MockDate.ToString("g", $EnglishCulture)
        Actual = Format-SDDateTime -Value $MockDate -Localization $English
    }
    @{
        Name = "DateTime - French with seconds"
        Expected = $MockDate.ToString("G", $FrenchCulture)
        Actual = Format-SDDateTime -Value $MockDate -IncludeSeconds -Localization $French
    }
    @{
        Name = "DateTime - English with seconds"
        Expected = $MockDate.ToString("G", $EnglishCulture)
        Actual = Format-SDDateTime -Value $MockDate -IncludeSeconds -Localization $English
    }
    @{
        Name = "DateTime - Null"
        Expected = "—"
        Actual = Format-SDDateTime -Value $null -Localization $English
    }

    # Boolean

    @{
        Name = "Boolean - French true"
        Expected = "Oui"
        Actual = Format-SDBoolean -Value $true -Localization $French
    }
    @{
        Name = "Boolean - French false"
        Expected = "Non"
        Actual = Format-SDBoolean -Value $false -Localization $French
    }
    @{
        Name = "Boolean - English true"
        Expected = "Yes"
        Actual = Format-SDBoolean -Value $true -Localization $English
    }
    @{
        Name = "Boolean - English false"
        Expected = "No"
        Actual = Format-SDBoolean -Value $false -Localization $English
    }
    @{
        Name = "Boolean - Null"
        Expected = "—"
        Actual = Format-SDBoolean -Value $null -Localization $English
    }

    # Count

    @{
        Name = "Count - French zero"
        Expected = "0 événement"
        Actual = Format-SDCount -Value 0 -UnitKey "Units.Event" -Localization $French
    }
    @{
        Name = "Count - French singular"
        Expected = "1 événement"
        Actual = Format-SDCount -Value 1 -UnitKey "Units.Event" -Localization $French
    }
    @{
        Name = "Count - French plural"
        Expected = "5 événements"
        Actual = Format-SDCount -Value 5 -UnitKey "Units.Event" -Localization $French
    }
    @{
        Name = "Count - English zero"
        Expected = "0 events"
        Actual = Format-SDCount -Value 0 -UnitKey "Units.Event" -Localization $English
    }
    @{
        Name = "Count - English singular"
        Expected = "1 event"
        Actual = Format-SDCount -Value 1 -UnitKey "Units.Event" -Localization $English
    }
    @{
        Name = "Count - English plural"
        Expected = "5 events"
        Actual = Format-SDCount -Value 5 -UnitKey "Units.Event" -Localization $English
    }
    @{
        Name = "Count - Legacy French"
        Expected = "2 éléments"
        Actual = Format-SDCount -Value 2 -Singular "élément" -Plural "éléments" -Localization $French
    }
    @{
        Name = "Count - Legacy English"
        Expected = "0 items"
        Actual = Format-SDCount -Value 0 -Singular "item" -Plural "items" -Localization $English
    }
    @{
        Name = "Count - Null"
        Expected = "—"
        Actual = Format-SDCount -Value $null -UnitKey "Units.Event" -Localization $English
    }

    # Duration

    @{
        Name = "Duration - French zero"
        Expected = "0 seconde"
        Actual = Format-SDDuration -Value ([timespan]::Zero) -Localization $French
    }
    @{
        Name = "Duration - English zero"
        Expected = "0 seconds"
        Actual = Format-SDDuration -Value ([timespan]::Zero) -Localization $English
    }
    @{
        Name = "Duration - French second"
        Expected = "1 seconde"
        Actual = Format-SDDuration -Value ([timespan]::FromSeconds(1)) -Localization $French
    }
    @{
        Name = "Duration - English second"
        Expected = "1 second"
        Actual = Format-SDDuration -Value ([timespan]::FromSeconds(1)) -Localization $English
    }
    @{
        Name = "Duration - French seconds"
        Expected = "45 secondes"
        Actual = Format-SDDuration -Value ([timespan]::FromSeconds(45)) -Localization $French
    }
    @{
        Name = "Duration - English minutes"
        Expected = "5 minutes"
        Actual = Format-SDDuration -Value ([timespan]::FromMinutes(5)) -Localization $English
    }
    @{
        Name = "Duration - French hours"
        Expected = "1 heure, 30 minutes"
        Actual = Format-SDDuration -Value ([timespan]::FromMinutes(90)) -Localization $French
    }
    @{
        Name = "Duration - English hours"
        Expected = "1 hour, 30 minutes"
        Actual = Format-SDDuration -Value ([timespan]::FromMinutes(90)) -Localization $English
    }
    @{
        Name = "Duration - French days"
        Expected = "2 jours, 4 heures, 15 minutes"
        Actual = Format-SDDuration -Value ([timespan]::new(2, 4, 15, 0)) -Localization $French
    }
    @{
        Name = "Duration - English days"
        Expected = "2 days, 4 hours, 15 minutes"
        Actual = Format-SDDuration -Value ([timespan]::new(2, 4, 15, 0)) -Localization $English
    }
    @{
        Name = "Duration - French exact day"
        Expected = "1 jour, 0 heure, 0 minute"
        Actual = Format-SDDuration -Value ([timespan]::FromDays(1)) -Localization $French
    }
    @{
        Name = "Duration - English exact day"
        Expected = "1 day, 0 hours, 0 minutes"
        Actual = Format-SDDuration -Value ([timespan]::FromDays(1)) -Localization $English
    }
    @{
        Name = "Duration - Null"
        Expected = "—"
        Actual = Format-SDDuration -Value $null -Localization $English
    }
)

# Status labels

$Statuses = @(
    @{ Value = "OK";      FR = "Conforme";      EN = "OK" }
    @{ Value = "Warning"; FR = "Avertissement"; EN = "Warning" }
    @{ Value = "Error";   FR = "Erreur";        EN = "Error" }
    @{ Value = "Unknown"; FR = "Indéterminé";   EN = "Unknown" }
    @{ Value = "Skipped"; FR = "Ignoré";        EN = "Skipped" }
    @{ Value = "Info";    FR = "Information";   EN = "Information" }
    @{ Value = "Invalid"; FR = "Indéterminé";   EN = "Unknown" }
    @{ Value = "";        FR = "—";            EN = "—" }
    @{ Value = "   ";     FR = "—";            EN = "—" }
    @{ Value = $null;     FR = "—";            EN = "—" }
)

foreach ($Status in $Statuses) {
    $Cases += @{
        Name = "Status - French - '$($Status.Value)'"
        Expected = $Status.FR
        Actual = Format-SDStatusLabel -Value $Status.Value -Localization $French
    }
    $Cases += @{
        Name = "Status - English - '$($Status.Value)'"
        Expected = $Status.EN
        Actual = Format-SDStatusLabel -Value $Status.Value -Localization $English
    }
}

# Interface statuses

$InterfaceStatuses = @(
    @{ Value = "Up";               FR = "Active";                     EN = "Active" }
    @{ Value = "Disconnected";     FR = "Déconnectée";                EN = "Disconnected" }
    @{ Value = "Disabled";         FR = "Désactivée";                 EN = "Disabled" }
    @{ Value = "Down";             FR = "Inactive";                   EN = "Inactive" }
    @{ Value = "Not Present";      FR = "Absente";                    EN = "Not present" }
    @{ Value = "Lower Layer Down"; FR = "Liaison inférieure inactive"; EN = "Lower layer down" }
    @{ Value = "Invalid";          FR = "Indéterminé";                EN = "Unknown" }
    @{ Value = "";                 FR = "—";                         EN = "—" }
    @{ Value = "   ";              FR = "—";                         EN = "—" }
    @{ Value = $null;              FR = "—";                         EN = "—" }
)

foreach ($Status in $InterfaceStatuses) {
    $Cases += @{
        Name = "Interface - French - '$($Status.Value)'"
        Expected = $Status.FR
        Actual = Format-SDInterfaceStatus -Value $Status.Value -Localization $French
    }
    $Cases += @{
        Name = "Interface - English - '$($Status.Value)'"
        Expected = $Status.EN
        Actual = Format-SDInterfaceStatus -Value $Status.Value -Localization $English
    }
}

# DHCP statuses

$DHCPStatuses = @(
    @{ Value = "Enabled";  FR = "Activé";      EN = "Enabled" }
    @{ Value = "Disabled"; FR = "Désactivé";   EN = "Disabled" }
    @{ Value = "Invalid";  FR = "Indéterminé"; EN = "Unknown" }
    @{ Value = "";         FR = "—";           EN = "—" }
    @{ Value = "   ";      FR = "—";           EN = "—" }
    @{ Value = $null;      FR = "—";           EN = "—" }
)

foreach ($Status in $DHCPStatuses) {
    $Cases += @{
        Name = "DHCP - French - '$($Status.Value)'"
        Expected = $Status.FR
        Actual = Format-SDDHCPStatus -Value $Status.Value -Localization $French
    }
    $Cases += @{
        Name = "DHCP - English - '$($Status.Value)'"
        Expected = $Status.EN
        Actual = Format-SDDHCPStatus -Value $Status.Value -Localization $English
    }
}

# Analysis values

$AnalysisValues = @(
    @{ Value = 85.5;    Unit = "%";          FR = "85,5 %";        EN = "85.5 %" }
    @{ Value = 12.5;    Unit = "ms";         FR = "12,5 ms";       EN = "12.5 ms" }
    @{ Value = 16.25;   Unit = "GiB";        FR = "16,25 GiB";     EN = "16.25 GiB" }
    @{ Value = 0;       Unit = "events";     FR = "0 événement";   EN = "0 events" }
    @{ Value = 1;       Unit = "events";     FR = "1 événement";   EN = "1 event" }
    @{ Value = 3;       Unit = "events";     FR = "3 événements";  EN = "3 events" }
    @{ Value = 3;       Unit = "événements"; FR = "3 événements";  EN = "3 events" }
    @{ Value = 0;       Unit = "groups";     FR = "0 groupe";      EN = "0 groups" }
    @{ Value = 1;       Unit = "groups";     FR = "1 groupe";      EN = "1 group" }
    @{ Value = 2;       Unit = "groups";     FR = "2 groupes";     EN = "2 groups" }
    @{ Value = 2;       Unit = "groupes";    FR = "2 groupes";     EN = "2 groups" }
    @{ Value = "Demo";  Unit = $null;       FR = "Demo";          EN = "Demo" }
    @{ Value = 42;      Unit = "custom";    FR = "42 custom";     EN = "42 custom" }
    @{ Value = $null;   Unit = "%";         FR = "—";             EN = "—" }
    @{ Value = "";      Unit = $null;       FR = "—";             EN = "—" }
    @{ Value = "   ";   Unit = $null;       FR = "—";             EN = "—" }
    @{ Value = 0;       Unit = "%";         FR = "0 %";           EN = "0 %" }
)

foreach ($Item in $AnalysisValues) {
    $Result = [PSCustomObject]@{
        Value = $Item.Value
        Unit = $Item.Unit
    }

    $Cases += @{
        Name = "Analysis - French - '$($Item.Value)' '$($Item.Unit)'"
        Expected = $Item.FR
        Actual = Format-SDAnalysisValue -Result $Result -Localization $French
    }
    $Cases += @{
        Name = "Analysis - English - '$($Item.Value)' '$($Item.Unit)'"
        Expected = $Item.EN
        Actual = Format-SDAnalysisValue -Result $Result -Localization $English
    }
}

# Execute assertions

$PassedCount = 0
$TotalCount = $Cases.Count

foreach ($Case in $Cases) {
    $Passed = Assert-SDTestResult `
        -TestName $Case.Name `
        -ExpectedResult $Case.Expected `
        -ActualResult $Case.Actual

    if ($Passed) {
        $PassedCount++
    }
}

Write-Host "`nFormatting localization test results"
Write-Host "Passed: $PassedCount"
Write-Host "Failed: $($TotalCount - $PassedCount)"
Write-Host "Total:  $TotalCount"

if ($PassedCount -ne $TotalCount) {
    throw "Formatting localization tests failed."
}
