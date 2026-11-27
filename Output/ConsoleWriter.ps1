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

    switch ($Results.Status) {
        "OK" { $Color = "Green" }
        "Warning" { $Color = "Yellow" }
        "Error" { $Color = "Red" }
        "Unknown" { $Color = "Gray" }
        default { $Color = "White" }
    }

    Write-Host "[$Status] " -ForegroundColor $Color -NoNewline
    Write-Host "$Target - $Message"
    
}