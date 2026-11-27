function Write-SDConsoleLine {
    param (
        [string]$Label,
        $Value
    )
    if ($null -eq $Value) {
        $Value = "Indisponible"
    }

    Write-Host("{0,-20} : {1}" -f $Label, $Value)
}

function Write-SDAnalysisResult {
    param (
        $Results
    )
    $Status = $Results.Status
    $Target = $Results.Target
    $Message = $Results.Message

    Write-Host("[$Status] $Target - $Message")
    
}