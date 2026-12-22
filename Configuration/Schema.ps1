function Get-SDConfigurationSchema {
    return @{
        General = @{
            Language = @{
                Type = "String"
                AllowedValues = @("fr-FR", "en-US")
            }
        }

        Memory = @{
            WarningThreshold = @{
                Type = "Double"
                Min = 0
                Max = 100
            }
            ErrorThreshold = @{
                Type = "Double"
                Min = 0
                Max = 100
            }
        }

        Network = @{
            DNSDomain = @{
                Type = "String"
            }
            PingCount = @{
                Type = "Integer"
                Min = 1
                Max = 10
            }
        }

        Reporting = @{
            ViewMode = @{
                Type = "String"
                AllowedValues = @("Detailed", "Summary")
            }
            OpenReport = @{
                Type = "Boolean"
            }
        }
    }
}