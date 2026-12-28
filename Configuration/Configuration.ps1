function Merge-SDConfiguration {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Defaults,

        [Parameter(Mandatory)]
        [hashtable]$Overrides
    )

    $Configuration = @{}

    foreach ($Source in @($Defaults, $Overrides)) {
        foreach ($Section in $Source.Keys) {
            if (-not $Configuration.ContainsKey($Section)) {
                $Configuration[$Section] = @{}
            }
            foreach($Key in $Source[$Section].Keys) {

                $Configuration[$Section][$Key] = $Source[$Section][$Key]
            }
        }
    }

    $Configuration
}

function Get-SDConfiguration {
    param(
        [string]$DefaultsPath = (Join-Path $PSScriptRoot "Defaults.conf"),
        [string]$ConfigPath = (Join-Path $PSScriptRoot "..\support-diagnostic.conf")
    )
    $Defaults = Import-SDIniFile -Path $DefaultsPath
    $Overrides = @{}

    if (Test-Path -LiteralPath $ConfigPath -PathType Leaf) {
        $Overrides = Import-SDIniFile -Path $ConfigPath

    } elseif (Test-Path -LiteralPath $ConfigPath -PathType Container) {
        throw "The configuration path '$ConfigPath' points to a directory instead of a file."
    } elseif ($PSBoundParameters.ContainsKey("ConfigPath")) {    
        throw "Configuration file '$ConfigPath' was not found."
    }

    $MergedConfig = Merge-SDConfiguration -Defaults $Defaults -Overrides $Overrides

    $Schema = Get-SDConfigurationSchema

    $ValidatedConfig = ConvertTo-SDValidatedConfiguration -Configuration $MergedConfig -Schema $Schema
    Assert-SDConfigurationConsistency -Configuration $ValidatedConfig
    return $ValidatedConfig
}
