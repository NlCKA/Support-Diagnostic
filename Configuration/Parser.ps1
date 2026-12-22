function Import-SDIniFile {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )
    try {
        $File = Get-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction Stop
    }
    catch {
        throw "Impossible de lire le fichier de configuration '$Path' : $($_.Exception.Message)"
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
                throw "Ligne ${LineNumber} : le nom de la section ne peut pas être vide."
            }
            if ($Configuration.ContainsKey($CurrentSection)) {
                throw "Ligne ${LineNumber} : la section '$CurrentSection' est déjà déclarée."
            } 
            $Configuration[$CurrentSection] = @{}
        } elseif ($Line -match '^([^=]*)=(.*)$') {                              # Regex that check for string like : Key = Value
            $Key = $Matches[1].Trim()
            $Value = $Matches[2].Trim()
            if ([string]::IsNullOrWhiteSpace($CurrentSection)) {
                throw "Ligne ${LineNumber} : un paramètre doit être déclaré dans une section."
            }
            if ([string]::IsNullOrWhiteSpace($Key)) {
                throw "Ligne ${LineNumber} : le nom de la clé ne peut pas être vide."
            }
            if ($Configuration[$CurrentSection].ContainsKey($Key)) {
                throw "Ligne ${LineNumber} : la clé '$Key' est déjà déclarée dans la section '$CurrentSection'."
            }

            $Configuration[$CurrentSection][$Key] = $Value
        } else {
            throw "Ligne ${LineNumber} : syntaxe de configuration invalide."
        }
    }
    $Configuration
}
