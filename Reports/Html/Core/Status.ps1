function Get-SDHtmlStatusClass {
    param (
        [string]$Status
    )
    switch ($Status) {
        'OK' { $Class = 'success' }
        'Warning' { $Class = 'warning' }
        'Error' { $Class = 'error' }
        'Unknown' { $Class = 'unknown' }
        'Skipped' { $Class = 'skipped' }
        'Info' { $Class = 'info' }
        Default { $Class = 'unknown' }
    }

    $Class
}