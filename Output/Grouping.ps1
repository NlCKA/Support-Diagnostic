function Merge-SDSkippedResults {
    param (
        [array]$Results
    )

    $SkippedResults = $Results | Where-Object { $_.Status -eq "Skipped" }
    $NonSkippedResults = $Results | Where-Object { $_.Status -ne "Skipped"}

    $GroupedSkip = $SkippedResults | Group-Object -Property Target, Message

    $MergedSkipResult = foreach ($Group in $GroupedSkip) {
        [PSCustomObject]@{
            ID = "GROUPED_SKIPPED"
            Status = "Skipped"
            Target = $Group.Group[0].Target
            Message = "$($Group.Group[0].Message) ($(Format-SDCount -Value $Group.Count -Singular 'contrôle ignoré' -Plural 'contrôles ignorés'))"
            Count = $Group.Count
        }
    }
    

    $FinalResult = @($NonSkippedResults) + @($MergedSkipResult)

    $FinalResult
}


