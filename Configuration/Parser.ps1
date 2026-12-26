function Import-SDIniFile {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )
    try {
        $File = Get-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction Stop
    }
    catch {
        throw "Unable to read configuration file '$Path': $($_.Exception.Message)"
    }

    $Configuration = @{}
    $LineNumber = 0
    $CurrentSection = $null

    foreach ($Line in $File) {
        $LineNumber += 1
        $Line = $Line.Trim()
        if ([string]::IsNullOrWhiteSpace($Line) -or $Line -match '^[#;]') {     # Regex that check for comments
            continue
        } elseif ($Line -match '^\[([^\[\]]*)\]$') {                            # Regex that check for string like : [exemple]
            $CurrentSection = $Matches[1].Trim()
            if ([string]::IsNullOrWhiteSpace($CurrentSection)){
                throw "Line ${LineNumber}: the section name cannot be empty."
            }
            if ($Configuration.ContainsKey($CurrentSection)) {
                throw "Line ${LineNumber}: section '$CurrentSection' is already defined."
            } 
            $Configuration[$CurrentSection] = @{}
        } elseif ($Line -match '^([^=]*)=(.*)$') {                              # Regex that check for string like : Key = Value
            $Key = $Matches[1].Trim()
            $Value = $Matches[2].Trim()
            if ([string]::IsNullOrWhiteSpace($CurrentSection)) {
                throw "Line ${LineNumber}: a parameter must be defined within a section."
            }
            if ([string]::IsNullOrWhiteSpace($Key)) {
                throw "Line ${LineNumber}: the key name cannot be empty."
            }
            if ($Configuration[$CurrentSection].ContainsKey($Key)) {
                throw "Line ${LineNumber}: key '$Key' is already defined in section '$CurrentSection'."
            }

            $Configuration[$CurrentSection][$Key] = $Value
        } else {
            throw "Line ${LineNumber}: invalid configuration syntax."
        }
    }
    $Configuration
}
