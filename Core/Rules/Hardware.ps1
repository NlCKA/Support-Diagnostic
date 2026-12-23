function Test-SDStorageRule {
    param (
        [nullable[double]]$Value,
        [string]$VolumeLetter,
        [double]$WarningThreshold = 20,
        [double]$ErrorThreshold = 10
    )

    $SpacePercentStatus = Get-SDThresholdStatus `
        -Value $Value `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold `
        -Direction "LowerIsWorse"

    switch ($SpacePercentStatus) {
        "OK" { 
            $SpaceStatusMessage = "Espace disque disponible suffisant"
            $MessageKey = "Rules.Hardware.Storage.SufficientSpace"
        }
        "Warning" { 
            $SpaceStatusMessage = "Espace disque disponible faible"
            $MessageKey = "Rules.Hardware.Storage.LowSpace"
        }
        "Error" { 
            $SpaceStatusMessage = "Espace disque disponible critique" 
            $MessageKey = "Rules.Hardware.Storage.CriticalSpace"
        }
        Default { 
            $SpaceStatusMessage = "Impossible de déterminer le statut du disque" 
            $MessageKey = "Rules.Hardware.Storage.UnknownStatus"
        }
    }

    return New-SDAnalysisResult `
        -ID "STORAGE_FREE_SPACE" `
        -Status $SpacePercentStatus `
        -Target "${VolumeLetter}:" `
        -Message $SpaceStatusMessage `
        -MessageKey $MessageKey `
        -Value $Value `
        -Unit "%" `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold `
        -AdditionalProperties @{
            Volume = $VolumeLetter
        }
}

function Test-SDMemoryRule {
    param (
        [nullable[double]]$Value,
        [double]$WarningThreshold = 80,
        [double]$ErrorThreshold = 90
    )
    $UsedPercentStatus = Get-SDThresholdStatus `
        -Value $Value `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold `
        -Direction "HigherIsWorse"

    switch ($UsedPercentStatus) {
        "OK" { 
            $MemoryStatusMessage = "Utilisation de la mémoire normale"
            $MessageKey = "Rules.Hardware.Memory.NormalUsage"
        }
        "Warning" { 
            $MemoryStatusMessage = "Utilisation de la mémoire élevée"
            $MessageKey = "Rules.Hardware.Memory.HighUsage"
        }
        "Error" { 
            $MemoryStatusMessage = "Utilisation de la mémoire critique"
            $MessageKey = "Rules.Hardware.Memory.CriticalUsage"
        }
        "Unknown" { 
            $MemoryStatusMessage = "Impossible de déterminer l'utilisation de la mémoire"
            $MessageKey = "Rules.Hardware.Memory.UnknownUsage"
        }
        Default { 
            $MemoryStatusMessage = "Impossible de déterminer le statut de la mémoire" 
            $MessageKey = "Rules.Hardware.Memory.UnknownStatus"
        }
    }

    $MemoryReturn = New-SDAnalysisResult `
        -ID "MEMORY_USED" `
        -Status $UsedPercentStatus `
        -Target "RAM" `
        -Message $MemoryStatusMessage `
        -MessageKey $MessageKey `
        -Value $Value `
        -Unit "%" `
        -WarningThreshold $WarningThreshold `
        -ErrorThreshold $ErrorThreshold

    return $MemoryReturn
}