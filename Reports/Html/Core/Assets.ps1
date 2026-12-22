function Add-SDHtmlAssets {
    param (
        [string]$Html
    )
    $CssReplace = '<link rel="stylesheet" href="style.css">'
    $JSReplace = '<script src="main.js"></script>'

    $CssPath = Join-Path -Path $PSScriptRoot -ChildPath '..\..\Templates\style.css'
    $JSPath = Join-Path -Path $PSScriptRoot -ChildPath '..\..\Templates\main.js'

    $CssContent = Get-Content -Raw -Encoding UTF8 -LiteralPath $CssPath
    $JSContent = Get-COntent -Raw -Encoding UTF8 -LiteralPath $JSPath

    $Html = $Html.Replace(
        $CssReplace, 
        "<style>`n$CssContent`n</style>"
    )
    $Html = $Html.Replace(
        $JSReplace, 
        "<script>`n$JSContent`n</script>"
    )

    $Html
}