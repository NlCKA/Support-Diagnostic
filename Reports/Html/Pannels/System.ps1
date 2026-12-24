function Get-SDHtmlSystemDetails  {
    param (
        [PSCustomObject]$Diagnostic,
        [pscustomobject]$Localization = (Get-SDLocalization)
    )

    $System = $Diagnostic.System
    
    $Replacements = @{
        '{{MANUFACTURER}}' = $System.Manufacturer
        '{{MODEL}}' = $System.Model
        '{{SERIAL_NUMBER}}' = $System.SerialNumber
        '{{BIOS_VERSION}}' = $System.BiosVersion
        '{{WINDOWS_VERSION}}' = $System.WindowsVersion
        '{{WINDOWS_BUILD}}' = $System.WindowsBuild
        '{{ARCHITECTURE}}' = $System.Architecture
        '{{LAST_BOOT_TIME}}' = (Format-SDDateTime -Value $System.LastBootTime -Localization $Localization)
    }
    $Replacements
}