
$ErrorActionPreference = "Stop"

. "$PSScriptRoot\..\Core\Result.ps1"
. "$PSScriptRoot\TestHelpers.ps1"

# Test 1: Minimal analysis result

$ActualResult = New-SDAnalysisResult `
    -ID "TEST_RULE" `
    -Status "OK" `
    -Target "Demo target" `
    -MessageKey "Rules.Test.Success"

$ExpectedResult = [PSCustomObject]@{
    ID = "TEST_RULE"
    Status = "OK"
    Target = "Demo target"
    TargetKey = ""
    Message = ""
    MessageKey = "Rules.Test.Success"
    Value = $null
    Unit = ""
    WarningThreshold = $null
    ErrorThreshold = $null
}

Compare-SDTestResults `
    -TestName "Minimal analysis result" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult

if (-not (Assert-SDTestResult `
    -TestName "Default arguments count" `
    -ExpectedResult 0 `
    -ActualResult $ActualResult.MessageArguments.Count)) {
    throw "Invalid default arguments."
}

if (-not (Assert-SDTestResult `
    -TestName "Arguments are an array" `
    -ExpectedResult $true `
    -ActualResult ($ActualResult.MessageArguments -is [array]))) {
    throw "Invalid arguments type."
}


# Test 2: Complete analysis result

$ActualResult = New-SDAnalysisResult `
    -ID "TEST_MEMORY" `
    -Status "Warning" `
    -Target "RAM" `
    -TargetKey "Rules.Test.Target" `
    -Message "High memory usage" `
    -MessageKey "Rules.Test.HighUsage" `
    -MessageArguments @(85, 80) `
    -Value 85 `
    -Unit "%" `
    -WarningThreshold 80 `
    -ErrorThreshold 90

$ExpectedResult = [PSCustomObject]@{
    ID = "TEST_MEMORY"
    Status = "Warning"
    Target = "RAM"
    TargetKey = "Rules.Test.Target"
    Message = "High memory usage"
    MessageKey = "Rules.Test.HighUsage"
    Value = 85
    Unit = "%"
    WarningThreshold = [double]80
    ErrorThreshold = [double]90
}

Compare-SDTestResults `
    -TestName "Complete analysis result" `
    -ExpectedResult $ExpectedResult `
    -ActualResult $ActualResult

$ArgumentsResult = [PSCustomObject]@{
    Count = $ActualResult.MessageArguments.Count
    First = $ActualResult.MessageArguments[0]
    Second = $ActualResult.MessageArguments[1]
}

Compare-SDTestResults `
    -TestName "Message arguments" `
    -ExpectedResult ([PSCustomObject]@{
        Count = 2
        First = 85
        Second = 80
    }) `
    -ActualResult $ArgumentsResult


# Test 3: Additional properties

$ActualResult = New-SDAnalysisResult `
    -ID "TEST_STORAGE" `
    -Status "Warning" `
    -Target "C:" `
    -MessageKey "Rules.Test.LowSpace" `
    -Value 15 `
    -AdditionalProperties @{
        Volume = "C"
        CustomFlag = $false
        CustomValue = $null
    }

Compare-SDTestResults `
    -TestName "Additional properties" `
    -ExpectedResult ([PSCustomObject]@{
        ID = "TEST_STORAGE"
        Status = "Warning"
        Volume = "C"
        CustomFlag = $false
        CustomValue = $null
    }) `
    -ActualResult $ActualResult


# Test 4: Additional property collisions

foreach ($PropertyName in @(
    "ID",
    "Status",
    "Target",
    "TargetKey",
    "Message",
    "MessageKey",
    "MessageArguments",
    "Value",
    "Unit",
    "WarningThreshold",
    "ErrorThreshold",
    "status"
)) {
    $ExceptionThrown = $false
    $AdditionalProperties = @{}
    $AdditionalProperties[$PropertyName] = "Invalid"

    try {
        $null = New-SDAnalysisResult `
            -ID "TEST_RULE" `
            -Status "OK" `
            -Target "Demo target" `
            -MessageKey "Rules.Test.Success" `
            -AdditionalProperties $AdditionalProperties
    }
    catch {
        $ExceptionThrown = $true
    }

    if (-not (Assert-SDTestResult `
        -TestName "Property collision: $PropertyName" `
        -ExpectedResult $true `
        -ActualResult $ExceptionThrown)) {
        throw "Property collision was not rejected."
    }
}


# Test 5: Supported statuses

foreach ($Status in @(
    "OK", "Warning", "Error", "Unknown", "Skipped", "Info"
)) {
    $ActualResult = New-SDAnalysisResult `
        -ID "TEST_RULE" `
        -Status $Status `
        -Target "Demo target" `
        -MessageKey "Rules.Test.Message"

    if (-not (Assert-SDTestResult `
        -TestName "Supported status: $Status" `
        -ExpectedResult $Status `
        -ActualResult $ActualResult.Status)) {
        throw "Supported status test failed."
    }
}


# Test 6: Unsupported status

$ExceptionThrown = $false

try {
    $null = New-SDAnalysisResult `
        -ID "TEST_RULE" `
        -Status "Invalid" `
        -Target "Demo target" `
        -MessageKey "Rules.Test.Message"
}
catch {
    $ExceptionThrown = $true
}

if (-not (Assert-SDTestResult `
    -TestName "Unsupported status rejected" `
    -ExpectedResult $true `
    -ActualResult $ExceptionThrown)) {
    throw "Unsupported status was not rejected."
}


Write-Host "`nResult test suite passed." -ForegroundColor Green
