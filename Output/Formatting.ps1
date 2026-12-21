function Format-SDSize {
    param (
        [Nullable[double]]$Value
    )
    
    if ($null -ne $Value) {
        $FormattedValue = "$Value GiB"
    } else {
        $FormattedValue = "Indisponible"
    }
    $FormattedValue
}

function Format-SDPercentage {
    param (
        [Nullable[double]]$Value
    )

    if ($null -ne $Value) {
        $FormattedValue = "$Value %"
    } else {
        $FormattedValue = "Indisponible"
    }
    $FormattedValue
}

function Format-SDDuration {
    param (
        [nullable[timespan]]$Value
    )

    if ($null -ne $Value) {
        $DayText = if ($Value.Days -eq 1) { "jour" } else { "jours" }
        $HourText = if ($Value.Hours -eq 1) { "heure" } else { "heures" }
        $MinuteText = if ($Value.Minutes -eq 1) { "minute" } else { "minutes" }
        $SecondText = if($Value.Seconds -eq 1) { "seconde" } else { "secondes" }
        if (0 -ne $Value.Days) {
            $FormattedValue = "$($Value.Days) $DayText, $($Value.Hours) $HourText, $($Value.Minutes) $MinuteText"
        } elseif ($Value.Hours -ne 0){
            $FormattedValue = "$($Value.Hours) $HourText, $($Value.Minutes) $MinuteText"
        } elseif ($Value.Minutes -ne 0) {
            $FormattedValue = "$($Value.Minutes) $MinuteText"
        } else {
            $FormattedValue = "$($Value.Seconds) $SecondText"
        }
    } else {
        $FormattedValue = "Indisponible"
    }
    $FormattedValue
}

function Format-SDStatusColor {
    param (
        $Value
    )

    switch ($Value) {
        "OK" { $Color = "Green" }
        "Warning" { $Color = "Yellow" }
        "Error" { $Color = "Red" }
        "Unknown" { $Color = "Gray" }
        "Info" { $Color = "Cyan" }
        "Skipped" { $Color = "DarkGray"}
        default { $Color = "White" }
    }

    $Color
}

function Format-SDAnalysisValue {
    param (
        $Result
    )

    if ($null -ne $Result.Value) {
        if ($Result.Unit -eq '%') {
            $Return = Format-SDPercentage -Value $Result.Value
        } elseif ([string]::IsNullOrWhiteSpace($Result.Unit)) {
            $Return = "$($Result.Value) $($Result.Unit)"
        } else {
            $Return = "$($Result.Value)"
        }
    } else {
        $Return = $null
    }

    $Return
}

function Format-SDDateTime {
    param (
        [Nullable[datetime]]$Value,
        [switch]$IncludeSeconds
    )
    if ($null -ne $Value) {

        if ($IncludeSeconds) {
            $Result = $Value.ToString("dd/MM/yyyy HH:mm:ss", [cultureinfo]"fr-FR")
        } else {
            $Result = $Value.ToString("dd/MM/yyyy HH:mm", [cultureinfo]"fr-FR")
        }
    } else {
        $Result = "—"
    }
    $Result
}
