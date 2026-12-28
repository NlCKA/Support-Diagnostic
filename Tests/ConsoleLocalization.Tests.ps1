. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Localization\Localization.ps1"
. "$PSScriptRoot\..\Core\Summary.ps1"
. "$PSScriptRoot\..\Output\Formatting.ps1"
. "$PSScriptRoot\..\Output\Grouping.ps1"
. "$PSScriptRoot\..\Output\ConsoleWriter.ps1"
. "$PSScriptRoot\..\Output\Console.ps1"
. "$PSScriptRoot\..\Core\Version.ps1"

$French = Get-SDLocalization -Language "fr-FR"
$English = Get-SDLocalization -Language "en-US"

# Mock diagnostic

$Diagnostic = [PSCustomObject]@{
    System = [PSCustomObject]@{
        ComputerName = "DEMO-PC-01"
        WindowsName = "Windows 11 Pro"
        Manufacturer = "Demo Manufacturer"
        UpTime = [TimeSpan]::new(2, 4, 15, 0)
    }

    Analysis = [PSCustomObject]@{
        Memory = @(
            [PSCustomObject]@{
                ID = "MEMORY_USED"
                Status = "Warning"
                Target = "RAM"
                Message = "Legacy memory message"
                MessageKey = "Rules.Hardware.Memory.HighUsage"
                MessageArguments = @(85.5)
                Value = 85.5
                Unit = "%"
            }
        )

        Storage = @(
            [PSCustomObject]@{
                ID = "STORAGE_FREE_SPACE"
                Status = "OK"
                Target = "C:"
                Message = "DEMO-STORAGE-OK"
                Value = 50
                Unit = "%"
            }
        )

        Network = @(
            [PSCustomObject]@{
                ID = "NETWORK_APIPA"
                Status = "Skipped"
                Target = "DEMO-WIFI"
                Message = "DEMO-INACTIVE-INTERFACE"
            }
            [PSCustomObject]@{
                ID = "NETWORK_GATEWAY"
                Status = "Skipped"
                Target = "DEMO-WIFI"
                Message = "DEMO-INACTIVE-INTERFACE"
            }
            [PSCustomObject]@{
                ID = "NETWORK_DEFAULT_ROUTE"
                Status = "Skipped"
                Target = "DEMO-WIFI"
                Message = "DEMO-INACTIVE-INTERFACE"
            }
        )

        Services = @()

        Connectivity = @(
            [PSCustomObject]@{
                ID = "CONNECTIVITY_DNS"
                Status = "OK"
                Target = "DNS"
                Message = "DEMO-DNS-OK"
                Value = 12.5
                Unit = "ms"
            }
        )

        Event = @(
            [PSCustomObject]@{
                ID = "EVENT_HARDWARE_ERROR"
                Status = "OK"
                Target = "Hardware"
                TargetKey = "Rules.EventLogs.HardwareError.Target"
                Message = "DEMO-EVENT-OK"
                Value = 0
                Unit = "events"
            }
        )
    }
}

# Capture console output

function Get-TestConsoleOutput {
    param (
        $Diagnostic,
        $Localization,
        [string]$ViewMode = "Detailed"
    )

    $Output = Show-SDDiagnostic `
        -Diagnostic $Diagnostic `
        -Localization $Localization `
        -ViewMode $ViewMode 6>&1

    return (($Output | ForEach-Object {
        $_.ToString()
    }) -join "`n")
}

$OriginalJson = ConvertTo-Json -InputObject $Diagnostic -Depth 10 -Compress

$FrenchDetailed = Get-TestConsoleOutput `
    -Diagnostic $Diagnostic -Localization $French

$EnglishDetailed = Get-TestConsoleOutput `
    -Diagnostic $Diagnostic -Localization $English

$FrenchSummary = Get-TestConsoleOutput `
    -Diagnostic $Diagnostic -Localization $French -ViewMode "Summary"

$EnglishSummary = Get-TestConsoleOutput `
    -Diagnostic $Diagnostic -Localization $English -ViewMode "Summary"

$Cases = @()

# Main sections

$Sections = @(
    @{ FR = "SYNTHÈSE"; EN = "SUMMARY" }
    @{ FR = "SYSTÈME"; EN = "SYSTEM" }
    @{ FR = "MATÉRIEL"; EN = "HARDWARE" }
    @{ FR = "SERVICES WINDOWS"; EN = "WINDOWS SERVICES" }
    @{ FR = "RÉSEAU"; EN = "NETWORK" }
    @{ FR = "JOURNAUX D'ÉVÉNEMENTS"; EN = "EVENT LOGS" }
)

foreach ($Section in $Sections) {
    $Cases += @(
        @{
            Name = "French section: $($Section.FR)"
            Expected = $true
            Actual = $FrenchDetailed.Contains("[$($Section.FR)]")
        }
        @{
            Name = "English section: $($Section.EN)"
            Expected = $true
            Actual = $EnglishDetailed.Contains("[$($Section.EN)]")
        }
    )
}

# Analysis sections

$AnalysisSections = @(
    @{ FR = "ANALYSE MÉMOIRE"; EN = "MEMORY ANALYSIS" }
    @{ FR = "STOCKAGE"; EN = "STORAGE" }
    @{ FR = "ANALYSE SERVICES"; EN = "SERVICE ANALYSIS" }
    @{ FR = "ANALYSE RÉSEAU"; EN = "NETWORK ANALYSIS" }
    @{ FR = "CONNECTIVITÉ RÉSEAU"; EN = "NETWORK CONNECTIVITY" }
    @{ FR = "ANALYSE ÉVÉNEMENTS"; EN = "EVENT ANALYSIS" }
)

foreach ($Section in $AnalysisSections) {
    $Cases += @(
        @{
            Name = "French analysis: $($Section.FR)"
            Expected = $true
            Actual = $FrenchDetailed.Contains("[$($Section.FR)]")
        }
        @{
            Name = "English analysis: $($Section.EN)"
            Expected = $true
            Actual = $EnglishDetailed.Contains("[$($Section.EN)]")
        }
    )
}

# System labels

$Labels = @(
    @{ FR = "Poste"; EN = "Computer" }
    @{ FR = "Windows"; EN = "Windows" }
    @{ FR = "Constructeur"; EN = "Manufacturer" }
    @{ FR = "Temps d'activité"; EN = "Uptime" }
    @{ FR = "Total"; EN = "Total" }
)

foreach ($Label in $Labels) {
    $Cases += @(
        @{
            Name = "French label: $($Label.FR)"
            Expected = $true
            Actual = $FrenchDetailed.Contains(
                ("{0,-20} :" -f $Label.FR)
            )
        }
        @{
            Name = "English label: $($Label.EN)"
            Expected = $true
            Actual = $EnglishDetailed.Contains(
                ("{0,-20} :" -f $Label.EN)
            )
        }
    )
}

# Status labels

$Statuses = @(
    @{ FR = "Conforme"; EN = "OK" }
    @{ FR = "Avertissement"; EN = "Warning" }
    @{ FR = "Erreur"; EN = "Error" }
    @{ FR = "Indéterminé"; EN = "Unknown" }
    @{ FR = "Ignoré"; EN = "Skipped" }
    @{ FR = "Information"; EN = "Information" }
)

foreach ($Status in $Statuses) {
    $Cases += @(
        @{
            Name = "French status: $($Status.FR)"
            Expected = $true
            Actual = $FrenchDetailed.Contains(
                ("{0,-20} :" -f $Status.FR)
            )
        }
        @{
            Name = "English status: $($Status.EN)"
            Expected = $true
            Actual = $EnglishDetailed.Contains(
                ("{0,-20} :" -f $Status.EN)
            )
        }
    )
}

# Localized values and messages

$FrenchMemoryMessage = Get-SDAnalysisMessage `
    -Result $Diagnostic.Analysis.Memory[0] `
    -Localization $French

$EnglishMemoryMessage = Get-SDAnalysisMessage `
    -Result $Diagnostic.Analysis.Memory[0] `
    -Localization $English

$Cases += @(
    @{
        Name = "French uptime"
        Expected = $true
        Actual = $FrenchDetailed.Contains(
            "2 jours, 4 heures, 15 minutes"
        )
    }
    @{
        Name = "English uptime"
        Expected = $true
        Actual = $EnglishDetailed.Contains(
            "2 days, 4 hours, 15 minutes"
        )
    }
    @{
        Name = "French percentage"
        Expected = $true
        Actual = $FrenchDetailed.Contains("(85,5 %)")
    }
    @{
        Name = "English percentage"
        Expected = $true
        Actual = $EnglishDetailed.Contains("(85.5 %)")
    }
    @{
        Name = "French latency"
        Expected = $true
        Actual = $FrenchDetailed.Contains("(12,5 ms)")
    }
    @{
        Name = "English latency"
        Expected = $true
        Actual = $EnglishDetailed.Contains("(12.5 ms)")
    }
    @{
        Name = "French event count"
        Expected = $true
        Actual = $FrenchDetailed.Contains("(0 événement)")
    }
    @{
        Name = "English event count"
        Expected = $true
        Actual = $EnglishDetailed.Contains("(0 events)")
    }
    @{
        Name = "French analysis message"
        Expected = $true
        Actual = $FrenchDetailed.Contains($FrenchMemoryMessage)
    }
    @{
        Name = "English analysis message"
        Expected = $true
        Actual = $EnglishDetailed.Contains($EnglishMemoryMessage)
    }
    @{
        Name = "French localized target"
        Expected = $true
        Actual = $FrenchDetailed.Contains("Matériel - DEMO-EVENT-OK")
    }
    @{
        Name = "English localized target"
        Expected = $true
        Actual = $EnglishDetailed.Contains("Hardware - DEMO-EVENT-OK")
    }
    @{
        Name = "French skipped counter"
        Expected = $true
        Actual = $FrenchDetailed.Contains("(3 contrôles ignorés)")
    }
    @{
        Name = "English skipped counter"
        Expected = $true
        Actual = $EnglishDetailed.Contains("(3 skipped checks)")
    }
    @{
        Name = "French empty section"
        Expected = $true
        Actual = $FrenchDetailed.Contains("Aucun contrôle disponible")
    }
    @{
        Name = "English empty section"
        Expected = $true
        Actual = $EnglishDetailed.Contains("No checks available")
    }
)

# Summary view filtering

$Cases += @(
    @{
        Name = "Summary: French no attention message"
        Expected = $true
        Actual = $FrenchSummary.Contains(
            "Aucun résultat nécessitant une attention"
        )
    }
    @{
        Name = "Summary: English no attention message"
        Expected = $true
        Actual = $EnglishSummary.Contains(
            "No results requiring attention"
        )
    }
    @{
        Name = "Summary: French warning preserved"
        Expected = $true
        Actual = $FrenchSummary.Contains($FrenchMemoryMessage)
    }
    @{
        Name = "Summary: English warning preserved"
        Expected = $true
        Actual = $EnglishSummary.Contains($EnglishMemoryMessage)
    }
)

$HiddenMessages = @(
    "DEMO-STORAGE-OK"
    "DEMO-INACTIVE-INTERFACE"
    "DEMO-DNS-OK"
    "DEMO-EVENT-OK"
)

foreach ($Message in $HiddenMessages) {
    $Cases += @(
        @{
            Name = "Detailed: French displays $Message"
            Expected = $true
            Actual = $FrenchDetailed.Contains($Message)
        }
        @{
            Name = "Detailed: English displays $Message"
            Expected = $true
            Actual = $EnglishDetailed.Contains($Message)
        }
        @{
            Name = "Summary: French hides $Message"
            Expected = $false
            Actual = $FrenchSummary.Contains($Message)
        }
        @{
            Name = "Summary: English hides $Message"
            Expected = $false
            Actual = $EnglishSummary.Contains($Message)
        }
    )
}

# Data preservation and untranslated keys

$Cases += @(
    @{
        Name = "French output: Computer name preserved"
        Expected = $true
        Actual = $FrenchDetailed.Contains("DEMO-PC-01")
    }
    @{
        Name = "English output: Computer name preserved"
        Expected = $true
        Actual = $EnglishDetailed.Contains("DEMO-PC-01")
    }
    @{
        Name = "French output: No untranslated console keys"
        Expected = $false
        Actual = ($FrenchDetailed -match 'Console\.(Sections|Labels|Analysis)\.')
    }
    @{
        Name = "English output: No untranslated console keys"
        Expected = $false
        Actual = ($EnglishDetailed -match 'Console\.(Sections|Labels|Analysis)\.')
    }
    @{
        Name = "French output: No untranslated rule keys"
        Expected = $false
        Actual = ($FrenchDetailed -match 'Rules\.[A-Za-z0-9_.]+')
    }
    @{
        Name = "English output: No untranslated rule keys"
        Expected = $false
        Actual = ($EnglishDetailed -match 'Rules\.[A-Za-z0-9_.]+')
    }
    @{
        Name = "Mutation: Original diagnostic unchanged"
        Expected = $OriginalJson
        Actual = (ConvertTo-Json -InputObject $Diagnostic -Depth 10 -Compress)
    }
)

# Execute assertions

$PassedCount = 0

foreach ($Case in $Cases) {
    $Passed = Assert-SDTestResult `
        -TestName $Case.Name `
        -ExpectedResult $Case.Expected `
        -ActualResult $Case.Actual

    if ($Passed) {
        $PassedCount++
    }
}

$TotalCount = $Cases.Count

if ($PassedCount -ne $TotalCount) {
    throw "Console localization tests failed: $PassedCount/$TotalCount passed."
}

Write-Host ""
Write-Host "Console localization tests: $PassedCount/$TotalCount passed." -ForegroundColor Green