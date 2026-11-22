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
        if (0 -ne $Value.Days) {
            $FormattedValue = "$($Value.Days) jours, $($Value.Hours) heures, $($Value.Minutes) minutes"
        } elseif ($Value.Hours -ne 0){
            $FormattedValue = "$($Value.Hours) heures, $($Value.Minutes) minutes"
        } elseif ($Value.Minutes -ne 0) {
            $FormattedValue = "$($Value.Minutes) minutes"
        } else {
            $FormattedValue = "0 minute"
        }
    } else {
        $FormattedValue = "Indisponible"
    }
    $FormattedValue
}