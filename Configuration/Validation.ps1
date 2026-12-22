function ConvertTo-SDValidatedConfiguration {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Configuration,

        [Parameter(Mandatory)]
        [hashtable]$Schema
    )

    $ValidatedConfiguration = @{}

    
    foreach ($Section in $Configuration.Keys) {
        if (-not $Schema.ContainsKey($Section)) {
            throw "Section de configuration inconnue : '$Section'."
        }
        foreach ($Key in $Configuration[$Section].Keys) {
            if (-not $Schema[$Section].ContainsKey($Key)) {
                throw "Paramètre de configuration inconnu : '$Section.$Key'."
            }
        }
    }

    foreach ($Section in $Schema.Keys) {
        if (-not $Configuration.ContainsKey($Section)) {
            throw "Section de configuration manquante : '$Section'."
        }
        $ValidatedConfiguration[$Section] = @{}

        foreach ($Key in $Schema[$Section].Keys) {
            if (-not $Configuration[$Section].ContainsKey($Key)) {
                throw "Paramètre de configuration manquant : '$Section.$Key'."
            }
            $Definition = $Schema[$Section][$Key]
            $Value = $Configuration[$Section][$Key]

            $ConvertedValue = ConvertTo-SDConfigurationValue -Value $Value -Type $Definition.Type -ParameterName "$Section.$Key"

            if ($Definition.ContainsKey("Min")) {
                if ($ConvertedValue -lt $Definition.Min) {
                    throw "Le paramètre '$Section.$Key' doit être supérieur ou égal à $($Definition.Min)."
                }
            }

            if ($Definition.ContainsKey("Max")) {
                if ($ConvertedValue -gt $Definition.Max) {
                    throw "Le paramètre '$Section.$Key' doit être inférieur ou égal à $($Definition.Max)."
                }
            }

            if ($Definition.ContainsKey("AllowedValues")) {
                if ($ConvertedValue -notin $Definition.AllowedValues){
                    throw "Le paramètre '$Section.$Key' doit prendre l'une des valeurs suivantes : $($Definition.AllowedValues -join ', ')."
                }
            }

            $ValidatedConfiguration[$Section][$Key] = $ConvertedValue
        }
    }   
    return $ValidatedConfiguration
}


function ConvertTo-SDConfigurationValue {
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Value,

        [Parameter(Mandatory)]
        [string]$Type,

        [Parameter(Mandatory)]
        [string]$ParameterName
    )

    
    switch ($Type) {
        'String' {
            if ([string]::IsNullOrWhiteSpace($Value)) {
                throw "Le paramètre '$ParameterName' ne peut pas être vide."
            }
            $ConvertedValue = $Value
        }
        'Integer' {
            $ConvertedValue = 0
            if (-not [int]::TryParse($Value, [ref] $ConvertedValue)) {
                throw "Le paramètre '$ParameterName' doit être un nombre entier valide."
            } 
        }
        'Double' {
            $ConvertedValue = 0.0

            if (-not [double]::TryParse($Value,
                [System.Globalization.NumberStyles]::Float,
                [System.Globalization.CultureInfo]::InvariantCulture,
                [ref]$ConvertedValue
            ) -or 
            [double]::IsNaN($ConvertedValue) -or
            [double]::IsInfinity($ConvertedValue)) {
                throw "Le paramètre '$ParameterName' doit être un nombre décimal valide."
            }
        }
        'Boolean' {
            $ConvertedValue = $false

            if (-not [bool]::TryParse($Value, [ref]$ConvertedValue)) {
                throw "Le paramètre '$ParameterName' doit être un booléen valide (true ou false)."
            }
        }
        'StringArray' {
            [string[]]$ConvertedValue = $Value -split "," | ForEach-Object {
                $_.Trim()
            }
            if ($ConvertedValue -contains "") {
                throw "Le paramètre '$ParameterName' doit contenir une liste de valeurs non vides séparées par des virgules."
            }
            return ,$ConvertedValue
        }
        Default { throw "Type de configuration non pris en charge : '$Type'." }
    }
    return $ConvertedValue
}

function Assert-SDConfigurationConsistency {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Configuration
    )
    $WarningThreshold = $Configuration.Memory.WarningThreshold
    $ErrorThreshold = $Configuration.Memory.ErrorThreshold

    if ($WarningThreshold -ge $ErrorThreshold) {
        throw "Le paramètre 'Memory.WarningThreshold' doit être strictement inférieur à 'Memory.ErrorThreshold'."
    }

}
