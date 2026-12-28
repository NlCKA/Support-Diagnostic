function Get-SDEventLogInfo {
    param (
        [validaterange(1,168)][int]$Hours = 24,
        [PSCustomObject]$Localization = (Get-SDLocalization),
        [string[]]$LogNames = @("System", "Application"),
        [int[]]$Levels = @(1, 2)
    )
    $ErrorMessage = $null
    $Events = $null
    $QualifiedError = $null
    $StartTime = (Get-Date) - (New-TimeSpan -Hours $Hours)
    try {
        $Events = Get-WinEvent -FilterHashtable @{ LogName=$LogNames; Level=$Levels; StartTime=$StartTime } -ErrorAction Stop
    }
    catch {
        $QualifiedError = $_.FullyQualifiedErrorId
        $ErrorMessage = $_.Exception.Message
    }
    if ($null -eq $QualifiedError) {
        $CollectionSucceeded = $true
    } elseif ($QualifiedError -like 'NoMatchingEventsFound*') {
        $CollectionSucceeded = $true
    } else {
        $CollectionSucceeded = $false
        Write-SDLocalizedWarning `
            -Key 'Collectors.EventLogsFailed' `
            -Localization $Localization `
            -Arguments @($ErrorMessage)
    }
    
    $CollectedEvents = @(foreach ($Log in $Events) {
        [PSCustomObject]@{
            EventID = $Log.ID
            EventLogName = $Log.LogName
            EventProvider = $Log.ProviderName
            EventLevel = $Log.Level
            EventLevelName = $Log.LevelDisplayName
            EventTimeCreation = $Log.TimeCreated
            EventMessage = $Log.Message
        }
    })
    $Return = [PSCustomObject]@{
        CollectionSucceeded = $CollectionSucceeded
        Hours = $Hours
        StartTime = $StartTime
        Events = $CollectedEvents 
        LogNames = $LogNames
        Levels = $Levels
    }
    $Return
}
