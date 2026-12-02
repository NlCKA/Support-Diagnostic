function Get-SDDiagnosticSummary {
    param (
        $Analysis
    )

    $AllResult = @(
        $Analysis.Memory
        $Analysis.Storage
        $Analysis.Network        
    ) | Where-Object { $null -ne $_ }

    $StatusList = @(
        'OK'
        'Warning'
        'Error'
        'Unknown'
        'Skipped'
        'Info'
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


# $Diagnostic = Invoke-SDDiagnostic
# $Analysis = $Diagnostic.Analysis

# $Summary = Get-SDDiagnosticSummary -Analysis $Analysis

# # $Summary

# Write-Host $Summary | Format-Table Name, Count
