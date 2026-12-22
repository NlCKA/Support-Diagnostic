function Format-SDSize {
    param (
        [Nullable[double]]$Value
    )
    
    if ($null -ne $Value) {
        $FormattedValue = "$($Value.ToString('0.##', [cultureinfo]'fr-FR')) GiB"
    } else {
        $FormattedValue = "—"
    }
    $FormattedValue
}

function Format-SDPercentage {
    param (
        [Nullable[double]]$Value
    )

    if ($null -ne $Value) {
        $FormattedValue = "$($Value.ToString('0.##', [cultureinfo]'fr-FR')) %"
    } else {
        $FormattedValue = "—"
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
        $FormattedValue = "—"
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

    if ($null -eq $Result.Value -or
        [string]::IsNullOrWhiteSpace([string]$Result.Value)) {
        $Return = "—"
    } elseif ($Result.Unit -eq '%') {
        $Return = Format-SDPercentage -Value $Result.Value
    } elseif ([string]::IsNullOrWhiteSpace($Result.Unit)) {
        $Return = "$($Result.Value)"
    } elseif ($Result.Unit -eq 'ms') {
        $Return = Format-SDLatency -Value $Result.Value
    } elseif ($Result.Unit -eq 'GiB') {
        $Return = Format-SDSize -Value $Result.Value 
    } elseif ($Result.Unit -eq "événements") {
        $Return = Format-SDCount -Value $Result.Value -Singular "événement" -Plural "événements"
    } elseif ($Result.Unit -eq "groupes") {
        $Return = Format-SDCount -Value $Result.Value -Singular "groupe" -Plural "groupes" 
    } else {
        $Return = "$($Result.Value) $($Result.Unit)"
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

function Format-SDLatency {
    param (
        [Nullable[double]]$Value
    )

    if ($null -ne $Value) {
        $FormattedValue = "$($Value.ToString('0.##', [cultureinfo]'fr-FR')) ms"
    } else {
        $FormattedValue = "—"
    }

    $FormattedValue
}

function Format-SDInterfaceStatus {
    param (
        [string]$Value
    )
    $FormattedText = switch ($Value) {
        "Up" { "Active" }
        "Disconnected" { "Déconnectée" }
        "Disabled" { "Désactivée" }
        "Down" { "Inactive" }
        "Not Present" { "Absente" }
        "Lower Layer Down" { "Liaison inférieure inactive" }
        { [string]::IsNullOrWhiteSpace($_) } { "—" }
        Default { "Indéterminé" }
    }
    $FormattedText
}

function Format-SDDHCPStatus {
    param (
        [string]$Value
    )
    $FormattedText = switch ($Value) {
        "Enabled" { "Activé" }
        "Disabled" { "Désactivé" }
        { [string]::IsNullOrWhiteSpace($_) } { "—" }
        Default { "Indéterminé" }
    }
    $FormattedText
}

function Format-SDBoolean {
    param (
        [nullable[bool]]$Value
    )

    if ($null -eq $Value) {
        $FormattedBool = "—"
    } elseif ($Value -eq $true) {
        $FormattedBool = "Oui"
    } else {
        $FormattedBool = "Non"
    }
    $FormattedBool
}

function Format-SDStatusLabel {
    param (
        [string]$Value
    )

    $FormattedText = switch ($Value) {
        "OK" { "Conforme" }
        "Warning" { "Avertissement" }
        "Error" { "Erreur" }
        "Unknown" { "Indéterminé" }
        "Skipped" { "Ignoré" }
        "Info" { "Information" }
        { [string]::IsNullOrWhiteSpace($_) } { "—" }
        Default { "Indéterminé" }
    }
    $FormattedText
}

function Format-SDCount {
    param (
        [Nullable[int]]$Value,
        [string]$Singular,
        [string]$Plural
    )

    if ($null -ne $Value){
        if ($Value -le 1) {
            $FormattedText = "$Value $Singular"
        } else {
            $FormattedText = "$Value $Plural"
        }
    } else {
        $FormattedText = "—"
    }
    $FormattedText
}
