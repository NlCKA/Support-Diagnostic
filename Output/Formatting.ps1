function Format-SDSize {
    param (
        [Nullable[double]]$Value,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $Culture = [System.Globalization.CultureInfo]::GetCultureInfo($Localization.Language)

    if ($null -ne $Value) {
        $FormattedValue = "$($Value.ToString('0.##', $Culture)) GiB"
    } else {
        $FormattedValue = "—"
    }
    $FormattedValue
}

function Format-SDPercentage {
    param (
        [Nullable[double]]$Value,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $Culture = [System.Globalization.CultureInfo]::GetCultureInfo($Localization.Language)
    

    if ($null -ne $Value) {
        $FormattedValue = "$($Value.ToString('0.##', $Culture)) %"
    } else {
        $FormattedValue = "—"
    }
    $FormattedValue
}

function Format-SDDuration {
    param (
        [nullable[timespan]]$Value,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )

    if ($null -ne $Value) {
        $Days = Format-SDCount -Value $Value.Days -UnitKey "Units.Day" -Localization $Localization
        $Hours = Format-SDCount -Value $Value.Hours -UnitKey "Units.Hour" -Localization $Localization
        $Minutes = Format-SDCount -Value $Value.Minutes -UnitKey "Units.Minute" -Localization $Localization
        $Seconds = Format-SDCount -Value $Value.Seconds -UnitKey "Units.Second" -Localization $Localization
        if ($Value.Days -ne 0) {
            $FormattedValue = "$Days, $Hours, $Minutes"
        } elseif ($Value.Hours -ne 0) {
            $FormattedValue = "$Hours, $Minutes"
        } elseif ($Value.Minutes -ne 0) {
            $FormattedValue = $Minutes
        } else {
            $FormattedValue = $Seconds
        }
    } else {
        return "—"
    }
    return $FormattedValue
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
        $Result,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )

    if ($null -eq $Result.Value -or
        [string]::IsNullOrWhiteSpace([string]$Result.Value)) {
        $Return = "—"
    } elseif ($Result.Unit -eq '%') {
        $Return = Format-SDPercentage -Value $Result.Value -Localization $Localization
    } elseif ([string]::IsNullOrWhiteSpace($Result.Unit)) {
        $Return = "$($Result.Value)"
    } elseif ($Result.Unit -eq 'ms') {
        $Return = Format-SDLatency -Value $Result.Value -Localization $Localization
    } elseif ($Result.Unit -eq 'GiB') {
        $Return = Format-SDSize -Value $Result.Value -Localization $Localization
   } elseif ($Result.Unit -in @("events", "événements")) {
        $Return = Format-SDCount -Value $Result.Value -UnitKey "Units.Event" -Localization $Localization
    } elseif ($Result.Unit -in @("groups", "groupes")) {
        $Return = Format-SDCount -Value $Result.Value -UnitKey "Units.Group" -Localization $Localization
    } else {
        $Return = "$($Result.Value) $($Result.Unit)"
    }

    $Return
}

function Format-SDDateTime {
    param (
        [Nullable[datetime]]$Value,
        [switch]$IncludeSeconds,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $Culture = [System.Globalization.CultureInfo]::GetCultureInfo($Localization.Language)

    if ($null -ne $Value) {

        if ($IncludeSeconds) {
            $Result = $Value.ToString("G", $Culture)
        } else {
            $Result = $Value.ToString("g", $Culture)
        }
    } else {
        $Result = "—"
    }
    $Result
}

function Format-SDLatency {
    param (
        [Nullable[double]]$Value,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $Culture = [System.Globalization.CultureInfo]::GetCultureInfo($Localization.Language)
    

    if ($null -ne $Value) {
        $FormattedValue = "$($Value.ToString('0.##', $Culture)) ms"
    } else {
        $FormattedValue = "—"
    }

    $FormattedValue
}

function Format-SDInterfaceStatus {
    param (
        [string]$Value,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $FormattedText = switch ($Value) {
        "Up" { "Network.InterfaceStatus.Up" }
        "Disconnected" { "Network.InterfaceStatus.Disconnected" }
        "Disabled" { "Network.InterfaceStatus.Disabled" }
        "Down" { "Network.InterfaceStatus.Down" }
        "Not Present" { "Network.InterfaceStatus.NotPresent" }
        "Lower Layer Down" { "Network.InterfaceStatus.LowerLayerDown" }
        { [string]::IsNullOrWhiteSpace($_) } { "—" }
        Default { "Common.Unknown" }
    }
    if ($FormattedText -eq "—") {
        return "—"
    }

    return Get-SDLocalizedString -Localization $Localization -Key $FormattedText
}

function Format-SDDHCPStatus {
    param (
        [string]$Value,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    $FormattedText = switch ($Value) {
        "Enabled" { "Network.DHCPStatus.Enabled" }
        "Disabled" { "Network.DHCPStatus.Disabled" }
        { [string]::IsNullOrWhiteSpace($_) } { "—" }
        Default { "Common.Unknown" }
    }
    if ($FormattedText -eq "—") {
        return "—"
    }

    return Get-SDLocalizedString -Localization $Localization -Key $FormattedText
}

function Format-SDBoolean {
    param (
        [nullable[bool]]$Value,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )

    if ($null -eq $Value) {
        $FormattedBool = "—"
    } elseif ($Value -eq $true) {
        $FormattedBool = "Common.Yes"
    } else {
        $FormattedBool = "Common.No"
    }
    if ($FormattedBool -eq "—") {
        return "—"
    }

    return Get-SDLocalizedString -Localization $Localization -Key $FormattedBool
}

function Format-SDStatusLabel {
    param (
        [string]$Value,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )

    $FormattedText = switch ($Value) {
        "OK" { "Status.OK" }
        "Warning" { "Status.Warning" }
        "Error" { "Status.Error" }
        "Unknown" { "Status.Unknown" }
        "Skipped" { "Status.Skipped" }
        "Info" { "Status.Info" }
        { [string]::IsNullOrWhiteSpace($_) } { "—" }
        Default { "Status.Unknown" }
    }
    if ($FormattedText -eq "—") {
        return "—"
    }

    return Get-SDLocalizedString -Localization $Localization -Key $FormattedText
}

function Format-SDCount {
    param (
        [Nullable[int]]$Value,
        [string]$Singular,
        [string]$Plural,
        [string]$UnitKey,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )
    
    if ($null -ne $Value){
        $Culture = [System.Globalization.CultureInfo]::GetCultureInfo($Localization.Language)
        $IsSingular = if ($Culture.TwoLetterISOLanguageName -eq 'fr') {
            $Value -eq 0 -or $Value -eq 1
        } else {
            $Value -eq 1
        }
        if ([string]::IsNullOrWhiteSpace($UnitKey)){
            if ($IsSingular) {
                $Text = $Singular
            } else {
                $Text = $Plural
            }
        } else {
            $TranslationKey = if ($IsSingular) {
                "$Unitkey.Singular"
            } else {
                "$UnitKey.Plural"
            }
            $Text = Get-SDLocalizedString -Localization $Localization -Key $TranslationKey
        }
    } else {
        return "—"
    }
    return "$Value $Text"
}

function Get-SDAnalysisMessage {
    param (
        [Parameter(Mandatory)]
        [PSCustomObject]$Result,

        [Parameter(Mandatory)]
        [PSCustomObject]$Localization
    )

    if (-not [string]::IsNullOrWhiteSpace($Result.MessageKey)) {
        $ResultTranslation = Get-SDLocalizedString `
            -Localization $Localization `
            -Key $Result.MessageKey `
            -Arguments $Result.MessageArguments

        if ($ResultTranslation -ne $Result.MessageKey) {
            return $ResultTranslation
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($Result.Message)){
        return $Result.Message
    }
    return "—"
}

function Get-SDAnalysisTarget {
    param (
        [Parameter(Mandatory)]
        [PSCustomObject]$Result,

        [Parameter(Mandatory)]
        [PSCustomObject]$Localization
    )
    if (-not [string]::IsNullOrWhiteSpace($Result.TargetKey)) {
        $ResultTranslation = Get-SDLocalizedString `
            -Localization $Localization `
            -Key $Result.TargetKey

        if ($ResultTranslation -ne $Result.TargetKey) {
            return $ResultTranslation
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($Result.Target)){
        return $Result.Target
    }
    return "—"
}
