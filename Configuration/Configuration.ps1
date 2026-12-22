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
        Throw "Le chemin de configuration '$ConfigPath' désigne un dossier et non un fichier."
    } elseif ($PSBoundParameters.ContainsKey("ConfigPath")) {    
        throw "Le fichier de configuration '$ConfigPath' est introuvable."
    }

    $MergedConfig = Merge-SDConfiguration -Defaults $Defaults -Overrides $Overrides

    $Schema = Get-SDConfigurationSchema

    $ValidatedConfig = ConvertTo-SDValidatedConfiguration -Configuration $MergedConfig -Schema $Schema
    Assert-SDConfigurationConsistency -Configuration $ValidatedConfig
    return $ValidatedConfig
}
