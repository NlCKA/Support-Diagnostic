function Merge-SDSkippedResults {
    param (
        [array]$Results,
        [PSCustomObject]$Localization = (Get-SDLocalization)
    )

    $SkippedResults = $Results | Where-Object { $_.Status -eq "Skipped" }
    $NonSkippedResults = $Results | Where-Object { $_.Status -ne "Skipped"}

    $GroupedSkip = $SkippedResults | Group-Object -Property @(
        {
            if ([string]::IsNullOrWhiteSpace($_.TargetKey)) {
                "raw:$($_.Target)"
            } else {
                "key:$($_.TargetKey)"
            }
        },
        {
            if ([string]::IsNullOrWhiteSpace($_.MessageKey)) {
                "raw:$($_.Message)"
            } else {
                "key:$($_.MessageKey)"
            }
        },
        {
            ConvertTo-Json -InputObject @($_.MessageArguments) -Compress -Depth 10
        }
    )

    $MergedSkipResult = foreach ($Group in $GroupedSkip) {
        $FirstResult = $Group.Group[0]
        $Target = Get-SDAnalysisTarget -Result $FirstResult -Localization $Localization
        $Message = Get-SDAnalysisMessage -Result $FirstResult -Localization $Localization
        $Count = Format-SDCount -Value $Group.Count -UnitKey "Units.SkippedCheck" -Localization $Localization

        [PSCustomObject]@{
            ID = "GROUPED_SKIPPED"
            Status = "Skipped"
            Target = $Target
            Message = "$Message ($Count)"
            Count = $Group.Count
        }
    }
    

    $FinalResult = @($NonSkippedResults) + @($MergedSkipResult)

    $FinalResult
}


