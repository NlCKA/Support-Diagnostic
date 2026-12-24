function Import-SDLocalization {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    try {
        $RawFile = Get-Content -Raw -LiteralPath $Path -Encoding UTF8 -ErrorAction Stop
    }
    catch {
        throw "Impossible de lire le fichier de traduction '$Path' : $($_.Exception.Message)"
    }
    try {
        $JsonObject = ConvertFrom-Json -InputObject $RawFile -ErrorAction Stop
    }
    catch {
        throw "Le fichier de traduction '$Path' contient un JSON invalide : $($_.Exception.Message)"
    }

    if ($JsonObject -isnot [pscustomobject] -or
        -not $RawFile.TrimStart().StartsWith("{")) {
        throw "Le fichier de traduction '$Path' doit contenir un objet JSON."
    }

    return $JsonObject

}


function Get-SDLocalization {
    param(
        [string]$Language = "fr-FR",
        [string]$FallbackLanguage = "fr-FR",
        [string]$LocalizationPath = $PSScriptRoot
    )
    $AvailableLanguages = @(Get-SDAvailableLanguages -LocalizationPath $LocalizationPath)
    
    if ($Language -notin $AvailableLanguages) {
        throw "La langue '$Language' n'est pas disponible."
    }
    if ($FallbackLanguage -notin $AvailableLanguages) {
        throw "La langue de secours '$FallbackLanguage' n'est pas disponible."
    }

    $FileLocation = Join-Path -Path $LocalizationPath "$Language.json"
    $FileFallback = Join-Path $LocalizationPath "$FallbackLanguage.json"
    
    $Translation = Import-SDLocalization -Path $FileLocation
    if ($Language -ne $FallbackLanguage) {
        $FallbackTranslation = Import-SDLocalization -Path $FileFallback
    } else {
        $FallbackTranslation = $Translation
    }

    return [PSCustomObject]@{
        Language = $Language
        FallbackLanguage = $FallbackLanguage
        Translations = $Translation
        FallbackTranslations = $FallbackTranslation
    }
}

function Find-SDTranslation {
    param(
        [Parameter(Mandatory)]
        [PSCustomObject]$Translations,

        [Parameter(Mandatory)]
        [string]$Key
    )

    $SplitKey = $Key -split '\.'
    $Current = $Translations
    foreach ($Segment in $SplitKey) {
        if ($Current -isnot [pscustomobject]) {
            return $null
        }
        $Property = $Current.PSObject.Properties[$Segment]
        if ($null -eq $Property) {
            return $null
        } 
        
        $Current = $Property.Value
    }
    if ($Current -is [string] -and
        -not [string]::IsNullOrWhiteSpace($Current)) {
        return $Current
    }
    return $null
}

function Get-SDLocalizedString {
    param(
        [Parameter(Mandatory)]
        [PSCustomObject]$Localization,

        [Parameter(Mandatory)]
        [string]$Key,

        [object[]]$Arguments
    )
    $Translation = Find-SDTranslation -Translations $Localization.Translations -Key $Key

    if ($null -eq $Translation) {
        $Translation = Find-SDTranslation $Localization.FallbackTranslations -Key $Key

        if ($null -eq $Translation) {
            return $Key
        }
    }
    if ($null -eq $Arguments -or $Arguments.Count -eq 0) {
        return $Translation
    }
    $Culture = [System.Globalization.CultureInfo]::GetCultureInfo($Localization.Language)

    return [string]::Format($Culture, $Translation, $Arguments)
}

function Get-SDAvailableLanguages {
    param(
        [string]$LocalizationPath = $PSScriptRoot
    )
    try {
        $JsonFile = Get-ChildItem -LiteralPath $LocalizationPath -Filter '*.json' -File -ErrorAction Stop
    }
    catch {
        Throw "Error loading file in $LocalizationPath"
    }

    $Languages = foreach ($File in $JsonFile) {
        $Language = $File.BaseName
        try {
            $Culture = [System.Globalization.CultureInfo]::GetCultureInfo($Language)
            if ($Culture.Name -eq $Language) {
                $Language
            }
        }
        catch {
            continue
        }
    }
    return $Languages
}

function Resolve-SDLanguage {
    param (
        [string]$Language
    )
    $AvailableLanguages = Get-SDAvailableLanguages -LocalizationPath $PSScriptRoot
    
    if ($PSBoundParameters.ContainsKey('Language')) {
        if ($AvailableLanguages -contains $Language) {
            return $Language
        } else {
            $Localization = Get-SDLocalization -Language 'en-US'

            $Message = Get-SDLocalizedString `
                -Key 'CLI.InvalidLanguage' `
                -Arguments @($Language, ($AvailableLanguages -join ', ')) `
                -Localization $Localization

            throw $Message
        }
    }
    
    $UICulture = Get-UICulture
    if ($null -ne $UICulture) {
        $UserLanguage = $UICulture.Name
        $UserGenericLanguage = $UICulture.TwoLetterISOLanguageName
        
    
        if ($AvailableLanguages -contains $UserLanguage) {
            return $UserLanguage
        } else {
            $ReturnLanguage = $AvailableLanguages | Where-Object {
                $_ -like "$UserGenericLanguage-*"
            } | Select-Object -First 1

            if (-not [string]::IsNullOrWhiteSpace($ReturnLanguage)) {
                return $ReturnLanguage
            }
        }
    }

    return 'en-US'
}

function Write-SDLocalizedWarning {
    param (
        [parameter(Mandatory=$true)]
        [string]$Key,
        
        [parameter(Mandatory=$true)]
        [pscustomobject]$Localization,

        [object[]]$Arguments
    )
    $Message = Get-SDLocalizedString -Key $Key -Localization $Localization -Arguments $Arguments
    
    Write-Warning $Message
}
