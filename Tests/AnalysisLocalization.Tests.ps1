
$ErrorActionPreference = "Stop"

. "$PSScriptRoot\TestHelpers.ps1"
. "$PSScriptRoot\..\Localization\Localization.ps1"
. "$PSScriptRoot\..\Output\Formatting.ps1"

$FrenchTranslations = [PSCustomObject]@{
    Test = [PSCustomObject]@{
        Message = "Diagnostic terminé"
        Target = "Matériel"
        Formatted = "Utilisation : {0} %"
        Fallback = "Message de secours"
        FallbackTarget = "Cible de secours"
    }
}

$EnglishTranslations = [PSCustomObject]@{
    Test = [PSCustomObject]@{
        Message = "Diagnostic completed"
        Target = "Hardware"
        Formatted = "Usage: {0}%"
    }
}

$French = [PSCustomObject]@{
    Language = "fr-FR"
    FallbackLanguage = "fr-FR"
    Translations = $FrenchTranslations
    FallbackTranslations = $FrenchTranslations
}

$English = [PSCustomObject]@{
    Language = "en-US"
    FallbackLanguage = "fr-FR"
    Translations = $EnglishTranslations
    FallbackTranslations = $FrenchTranslations
}

$Cases = @(
    @{
        Name = "French translation"
        Localization = $French
        Result = [PSCustomObject]@{
            MessageKey = "Test.Message"
            MessageArguments = @()
            Message = "Legacy message"
            TargetKey = "Test.Target"
            Target = "Legacy target"
        }
        ExpectedMessage = "Diagnostic terminé"
        ExpectedTarget = "Matériel"
    }
    @{
        Name = "English translation"
        Localization = $English
        Result = [PSCustomObject]@{
            MessageKey = "Test.Message"
            MessageArguments = @()
            Message = "Legacy message"
            TargetKey = "Test.Target"
            Target = "Legacy target"
        }
        ExpectedMessage = "Diagnostic completed"
        ExpectedTarget = "Hardware"
    }
    @{
        Name = "French formatted message"
        Localization = $French
        Result = [PSCustomObject]@{
            MessageKey = "Test.Formatted"
            MessageArguments = @(85.5)
            Target = "RAM"
        }
        ExpectedMessage = "Utilisation : 85,5 %"
        ExpectedTarget = "RAM"
    }
    @{
        Name = "English formatted message"
        Localization = $English
        Result = [PSCustomObject]@{
            MessageKey = "Test.Formatted"
            MessageArguments = @(85.5)
            Target = "RAM"
        }
        ExpectedMessage = "Usage: 85.5%"
        ExpectedTarget = "RAM"
    }
    @{
        Name = "Fallback language"
        Localization = $English
        Result = [PSCustomObject]@{
            MessageKey = "Test.Fallback"
            MessageArguments = @()
            TargetKey = "Test.FallbackTarget"
            Message = "Legacy message"
            Target = "Legacy target"
        }
        ExpectedMessage = "Message de secours"
        ExpectedTarget = "Cible de secours"
    }
    @{
        Name = "Legacy JSON result"
        Localization = $English
        Result = [PSCustomObject]@{
            Message = "Legacy message"
            Target = "Legacy target"
        }
        ExpectedMessage = "Legacy message"
        ExpectedTarget = "Legacy target"
    }
    @{
        Name = "Unknown translation keys"
        Localization = $English
        Result = [PSCustomObject]@{
            MessageKey = "Test.MissingMessage"
            TargetKey = "Test.MissingTarget"
            Message = "Legacy message"
            Target = "Legacy target"
        }
        ExpectedMessage = "Legacy message"
        ExpectedTarget = "Legacy target"
    }
    @{
        Name = "Empty translation keys"
        Localization = $English
        Result = [PSCustomObject]@{
            MessageKey = ""
            TargetKey = ""
            Message = "Legacy message"
            Target = "Legacy target"
        }
        ExpectedMessage = "Legacy message"
        ExpectedTarget = "Legacy target"
    }
    @{
        Name = "Whitespace translation keys"
        Localization = $English
        Result = [PSCustomObject]@{
            MessageKey = "   "
            TargetKey = "   "
            Message = "Legacy message"
            Target = "Legacy target"
        }
        ExpectedMessage = "Legacy message"
        ExpectedTarget = "Legacy target"
    }
    @{
        Name = "Unknown keys without fallback values"
        Localization = $English
        Result = [PSCustomObject]@{
            MessageKey = "Test.MissingMessage"
            TargetKey = "Test.MissingTarget"
        }
        ExpectedMessage = "—"
        ExpectedTarget = "—"
    }
    @{
        Name = "Null values"
        Localization = $English
        Result = [PSCustomObject]@{
            Message = $null
            Target = $null
        }
        ExpectedMessage = "—"
        ExpectedTarget = "—"
    }
    @{
        Name = "Empty values"
        Localization = $English
        Result = [PSCustomObject]@{
            Message = ""
            Target = ""
        }
        ExpectedMessage = "—"
        ExpectedTarget = "—"
    }
    @{
        Name = "Whitespace values"
        Localization = $English
        Result = [PSCustomObject]@{
            Message = "   "
            Target = "   "
        }
        ExpectedMessage = "—"
        ExpectedTarget = "—"
    }
    @{
        Name = "Empty result"
        Localization = $English
        Result = [PSCustomObject]@{}
        ExpectedMessage = "—"
        ExpectedTarget = "—"
    }
)

$PassedCount = 0
$TotalCount = 0

foreach ($Case in $Cases) {
    Write-Host "`n[TEST] $($Case.Name)" -ForegroundColor Cyan

    $Before = $Case.Result | ConvertTo-Json -Depth 10 -Compress

    $ActualMessage = Get-SDAnalysisMessage `
        -Result $Case.Result `
        -Localization $Case.Localization

    $ActualTarget = Get-SDAnalysisTarget `
        -Result $Case.Result `
        -Localization $Case.Localization

    $After = $Case.Result | ConvertTo-Json -Depth 10 -Compress

    $Assertions = @(
        (Assert-SDTestResult `
            -TestName "Message" `
            -ExpectedResult $Case.ExpectedMessage `
            -ActualResult $ActualMessage)

        (Assert-SDTestResult `
            -TestName "Target" `
            -ExpectedResult $Case.ExpectedTarget `
            -ActualResult $ActualTarget)

        (Assert-SDTestResult `
            -TestName "Original result unchanged" `
            -ExpectedResult $Before `
            -ActualResult $After)
    )

    $TotalCount += $Assertions.Count
    $PassedCount += @($Assertions | Where-Object { $_ -eq $true }).Count
}

Write-Host "`nAnalysis localization test results"
Write-Host "Passed: $PassedCount"
Write-Host "Failed: $($TotalCount - $PassedCount)"
Write-Host "Total:  $TotalCount"

if ($PassedCount -ne $TotalCount) {
    throw "Analysis localization tests failed."
}
