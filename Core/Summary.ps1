function Get-SDDiagnosticSummary {
    param (
        $Analysis
    )

    $AllResult = @(
        @(
            $Analysis.Memory
            $Analysis.Storage
            $Analysis.Network        
        ) | Where-Object { $null -ne $_ }
    )

    $AllResult = @(
        @(
            $Analysis.Memory
            $Analysis.Storage
            $Analysis.Network
            $Analysis.Services
            $Analysis.Event
            $Analysis.Connectivity
        ) | Where-Object { $null -ne $_ }
    )

    $Result = [ordered]@{
        Total = $AllResult.Count
    }

    foreach ($Status in $StatusList) {
        $Result[$Status] = @(
            $AllResult | Where-Object { $_.Status -eq $Status }
        ).Count
    }

    $Result = [PSCustomObject]$Result

    $Result
}

