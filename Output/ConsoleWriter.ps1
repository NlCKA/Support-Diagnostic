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
        $Results,
        [ValidateSet("Summary", "Detailed")][string]$Mode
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
    
function Write-SDAnalysisSection {
    param (
        [string]$Title,
        [array]$Results,
        [ValidateSet("Summary", "Detailed")]
        [string]$ViewMode = "Detailed"
    )

    Write-Host "`t[$Title]"

    $FilteredObject = @(
        $Results | Where-Object {
            $ViewMode -eq "Detailed" -or
            $_.Status -in @("Warning", "Error", "Unknown")
        }
    )

    if ($FilteredObject.Count -gt 0) {
        foreach ($Object in $FilteredObject) {
            Write-Host "`t`t" -NoNewline
            Write-SDAnalysisResult -Result $Object
        }
    } elseif ($Results.Count -gt 0) {
        Write-Host "`t`tAucun résultat nécessitant une attention"
    } else {
        Write-Host "`t`tAucun contrôle disponible"
    }
     
}