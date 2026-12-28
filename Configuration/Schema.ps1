function Get-SDConfigurationSchema {
    return @{
        General = @{
            Language = @{
                Type = "String"
                AllowedValues = @('Auto') + @(Get-SDAvailableLanguages)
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

        Storage = @{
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
            InternetDestination = @{
                Type = "String"
            }
            DNSDomain = @{
                Type = "String"
            }
            PingCount = @{
                Type = "Integer"
                Min = 1
                Max = 10
            }
            PingTimeout = @{
                Type = "Integer"
                Min = 100
                Max = 10000
            }
            LatencyWarningThreshold = @{
                Type = "Double"
                Min = 0
            }
            LatencyErrorThreshold = @{
                Type = "Double"
                Min = 0
            }
        }

        EventLogs = @{
            Hours = @{
                Type = "Integer"
                Min = 1
                Max = 168
            }
            RecurringEventThreshold = @{
                Type = "Integer"
                Min = 2
            }
            LogNames = @{
                Type = "StringArray"
            }
            Levels = @{
                Type = "IntegerArray"
                Min = 1
                Max = 5
            }
        }

        Services = @{
            MonitoredServices = @{
                Type = "StringArray"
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
            OutputPath = @{
                Type = "String"
            }
            OutputFormats = @{
                Type = "StringArray"
                AllowEmpty = $true
                AllowedValues = @("Html", "Json", "Txt")
            }
            Theme = @{
                Type = "String"
                AllowedValues = @("Auto", "Light", "Dark")
            }
        }
    }
}