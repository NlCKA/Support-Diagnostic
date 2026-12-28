function Export-SDJsonReport {
    param (
        [Parameter(Mandatory = $true)][PSCustomObject]$Diagnostic,
        [Parameter(Mandatory = $true)][string]$Path,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )
    $JsonText = $null
    try {
        $JsonText = $Diagnostic | ConvertTo-Json -Depth 10 -ErrorAction Stop
    }
    catch {
        $Message = Get-SDLocalizedString -Key 'JsonReport.Export.ConversionFailed' -Localization $Localization
        throw "${Message} : $($_.Exception.Message)"
    }

    if (-not [string]::IsNullOrWhiteSpace($JsonText)) {
        try {
            Set-Content -LiteralPath $Path -Encoding UTF8 -Value $JsonText -ErrorAction Stop
        }
        catch {
            $Message = Get-SDLocalizedString -Key 'JsonReport.Export.SaveFailed' -Localization $Localization
            throw "${Message} : $($_.Exception.Message)"
        }
    } else {
        $Message = Get-SDLocalizedString -Key 'JsonReport.Export.EmptyContent' -Localization $Localization
        throw $Message
    } 
    $Message = Get-SDLocalizedString -Key 'JsonReport.Export.SaveSucceeded' -Localization $Localization
    Write-Host $Message -ForegroundColor Green
}

function Import-SDJsonReport {
    param (
        [Parameter(Mandatory = $true)][string]$Path,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )

    try {
        $Content = Get-Content -Raw -LiteralPath $Path -Encoding UTF8 -ErrorAction Stop
    }
    catch {
        $Message = Get-SDLocalizedString -Key 'JsonReport.Import.ReadFailed' -Localization $Localization
        throw "${Message} : $($_.Exception.Message)"
    }
    try {
        $DeserializedContent = $Content | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        $Message = Get-SDLocalizedString -Key 'JsonReport.Import.DeserializationFailed' -Localization $Localization
        throw "${Message} : $($_.Exception.Message)"
    }
    $RequiredProperties = @(
        'StartedAt'
        'FinishedAt'
        'Duration'
        'System'
        'Hardware'
        'Network'
        'Services'
        'EventLogs'
        'Connectivity'
        'Analysis'
        'Summary'
    )

    if ($DeserializedContent -isnot [PSCustomObject]) {
        $Message = Get-SDLocalizedString -Key 'JsonReport.Import.InvalidStructure' -Localization $Localization
        throw $Message
    }

    foreach ($Property in $RequiredProperties) {
        if ($Property -notin $DeserializedContent.PSObject.Properties.Name) {
            $Message = Get-SDLocalizedString -Key 'JsonReport.Import.InvalidStructure' -Localization $Localization
            throw "${Message} : $Property"
        }
    }

    try {
    if ($null -ne $DeserializedContent.System.UpTime) {
        if ($null -eq $DeserializedContent.System.UpTime.Ticks) {
            throw 'Invalid System.UpTime.Ticks'
        }

        $DeserializedContent.System.UpTime = [timespan]::FromTicks(
            $DeserializedContent.System.UpTime.Ticks
        )
    }

    if ($null -ne $DeserializedContent.Duration) {
        if ($null -eq $DeserializedContent.Duration.Ticks) {
            throw 'Invalid Duration.Ticks'
        }

        $DeserializedContent.Duration = [timespan]::FromTicks(
            $DeserializedContent.Duration.Ticks
        )
    }
}
catch {
    $Message = Get-SDLocalizedString -Key 'JsonReport.Import.RestorationFailed' -Localization $Localization
    throw "${Message} : $($_.Exception.Message)"
}

return $DeserializedContent
}



