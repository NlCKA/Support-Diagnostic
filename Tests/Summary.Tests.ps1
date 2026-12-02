. "$PSScriptRoot\..\Core\Summary.ps1"

$MockAnalysis = [PSCustomObject]@{
    

    Memory = [PSCustomObject]@{
        Status = "Warning"
    }

    Storage = @(
        [PSCustomObject]@{
            Status = "OK"
        }
        [PSCustomObject]@{
            Status = "OK"
        }
        [PSCustomObject]@{
            Status = "Error"
        }
    )

    Network = @(
        [PSCustomObject]@{
            Status = "OK"
        }
        [PSCustomObject]@{
            Status = "OK"
        }
        [PSCustomObject]@{
            Status = "OK"
        }
        [PSCustomObject]@{
            Status = "Skipped"
        }
    )
}

$ActualResult = Get-SDDiagnosticSummary -Analysis $MockAnalysis

$ExpectedResult = [PSCustomObject]@{
    Total   = 1
    OK      = 0
    Warning = 1
    Error   = 0
    Unknown = 0
    Skipped = 0
    Info    = 0
}

Compare-SDTestResults -TestName "Mixed diagnostic results" -ExpectedResult $ExpectedResult -ActualResult $ActualResult
