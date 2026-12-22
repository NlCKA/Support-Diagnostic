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