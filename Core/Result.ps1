function New-SDAnalysisResult {
    param (
        [Parameter(Mandatory)]
        [string]$ID,

        [Parameter(Mandatory)]
        [ValidateSet("OK", "Warning", "Error", "Unknown", "Skipped", "Info")]
        [string]$Status,

        [Parameter(Mandatory)]
        [string]$Target,
        [string]$TargetKey,
        [string]$Message,

        [Parameter(Mandatory)]
        [string]$MessageKey,
        [object[]]$MessageArguments = @(),
        [object]$Value,
        [string]$Unit,
        [hashtable]$AdditionalProperties = @{},
        [Nullable[double]]$WarningThreshold,
        [Nullable[double]]$ErrorThreshold
    )

    $Result =[PSCustomObject]@{
        ID = $ID
        Status = $Status
        Target = $Target
        TargetKey = $TargetKey
        Message = $Message
        MessageKey = $MessageKey
        MessageArguments = $MessageArguments
        Value = $Value
        Unit = $Unit
        WarningThreshold = $WarningThreshold
        ErrorThreshold   = $ErrorThreshold
    }

    foreach ($Key in $AdditionalProperties.Keys) {
        if ($null -ne $Result.PSObject.Properties[$Key]) {
            throw "La propriété supplémentaire '$Key' existe déjà dans le résultat d'analyse."
        }

        $Result | Add-Member `
            -MemberType NoteProperty `
            -Name $Key `
            -Value $AdditionalProperties[$Key]
    }

    return $Result
}