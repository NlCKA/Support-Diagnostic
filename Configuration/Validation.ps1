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
            throw "Unknown configuration section: '$Section'."
        }
        foreach ($Key in $Configuration[$Section].Keys) {
            if (-not $Schema[$Section].ContainsKey($Key)) {
                throw "Unknown configuration parameter: '$Section.$Key'."
            }
        }
    }

    foreach ($Section in $Schema.Keys) {
        if (-not $Configuration.ContainsKey($Section)) {
            throw "Missing configuration section: '$Section'."
        }
        $ValidatedConfiguration[$Section] = @{}

        foreach ($Key in $Schema[$Section].Keys) {
            if (-not $Configuration[$Section].ContainsKey($Key)) {
                throw "Missing configuration parameter: '$Section.$Key'."
            }
            $Definition = $Schema[$Section][$Key]
            $Value = $Configuration[$Section][$Key]

            $ConvertedValue = ConvertTo-SDConfigurationValue `
                -Value $Value `
                -Type $Definition.Type `
                -ParameterName "$Section.$Key" `
                -AllowEmpty ([bool]$Definition.AllowEmpty)

            foreach ($Item in @($ConvertedValue)) {
                if ($Definition.ContainsKey("Min")) {
                    if ($Item -lt $Definition.Min) {
                        throw "The parameter '$Section.$Key' must be greater than or equal to $($Definition.Min)."
                    }
                }
    
                if ($Definition.ContainsKey("Max")) {
                    if ($Item -gt $Definition.Max) {
                        throw "The parameter '$Section.$Key' must be less than or equal to $($Definition.Max)."
                    }
                }
    
                if ($Definition.ContainsKey("AllowedValues")) {
                    if ($Item -notin $Definition.AllowedValues){
                        throw "The parameter '$Section.$Key' must be one of the following values: $($Definition.AllowedValues -join ', ')."
                    }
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
        [string]$ParameterName,

        [bool]$AllowEmpty = $false
    )

    
    switch ($Type) {
        'String' {
            if ([string]::IsNullOrWhiteSpace($Value)) {
                throw "The parameter '$ParameterName' cannot be empty."
            }
            $ConvertedValue = $Value
        }
        'Integer' {
            $ConvertedValue = 0
            if (-not [int]::TryParse($Value, [ref] $ConvertedValue)) {
                throw "The parameter '$ParameterName' must be a valid integer."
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
                throw "The parameter '$ParameterName' must be a valid decimal number."
            }
        }
        'Boolean' {
            $ConvertedValue = $false

            if (-not [bool]::TryParse($Value, [ref]$ConvertedValue)) {
                throw "The parameter '$ParameterName' must be a valid boolean (true or false)."
            }
        }
        'StringArray' {
            if ($AllowEmpty -and [string]::IsNullOrWhiteSpace($Value)) {
                return ,([string[]]@())
            }

            [string[]]$ConvertedValue = $Value -split "," | ForEach-Object {
                $_.Trim()
            }

            if ($ConvertedValue -contains "") {
                throw "The parameter '$ParameterName' must contain a comma-separated list of non-empty values."
            }

            return ,$ConvertedValue
        }
        'IntegerArray' {
            if ($AllowEmpty -and [string]::IsNullOrWhiteSpace($Value)) {
                return ,([int[]]@())
            }

            [string[]]$Elements = $Value -split ","
            [int[]]$ConvertedValue = @()

            foreach ($Element in $Elements) {
                $ParsedValue = 0

                if (-not [int]::TryParse($Element.Trim(), [ref]$ParsedValue)) {
                    throw "The parameter '$ParameterName' must contain a comma-separated list of valid integers."
                }

                $ConvertedValue += $ParsedValue
            }

            return ,$ConvertedValue
        }
        Default { throw "Unsupported configuration type: '$Type'." }
    }
    return $ConvertedValue
}

function Assert-SDConfigurationConsistency {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Configuration
    )
    $MemoryWarningThreshold = $Configuration.Memory.WarningThreshold
    $MemoryErrorThreshold = $Configuration.Memory.ErrorThreshold
    
    $StorageWarningThreshold = $Configuration.Storage.WarningThreshold
    $StorageErrorThreshold = $Configuration.Storage.ErrorThreshold
    
    $LatencyWarningThreshold = $Configuration.Network.LatencyWarningThreshold
    $LatencyErrorThreshold = $Configuration.Network.LatencyErrorThreshold

    

    if ($MemoryWarningThreshold -ge $MemoryErrorThreshold) {
        throw "The parameter 'Memory.WarningThreshold' must be strictly less than 'Memory.ErrorThreshold'."
    }

    if ($StorageErrorThreshold -ge $StorageWarningThreshold) {
        throw "The parameter 'Storage.WarningThreshold' must be strictly greater than 'Storage.ErrorThreshold'."
    }

    if ($LatencyWarningThreshold -ge $LatencyErrorThreshold) {
        throw "The parameter 'Network.LatencyWarningThreshold' must be strictly less than 'Network.LatencyErrorThreshold'."
    }

}
