# Generate the Android download details from the signed build in staging.
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    $json = [IO.File]::ReadAllText((Resolve-Path 'staging/release.js')).Replace('window.edenRelease = ','').Trim().TrimEnd(';')
    $release = $json | ConvertFrom-Json
    if ($release.version -notmatch '^\d+\.\d+\.\d+$' -or $release.build -notmatch '^\d+$') { throw 'Expected a versioned release' }
    $file = "eden-$($release.version)-$($release.build).apk"
    if ($file -ne $release.file) { throw 'Unexpected APK name' }
    $apk = Get-Item "staging/$file"
    if ((Get-FileHash -LiteralPath $apk.FullName).Hash -ne $release.sha256) {throw 'Invalid APK checksum'}
    $site = (Resolve-Path 'website/index.html').Path
    $html = [IO.File]::ReadAllText($site)
    $html = $html -replace 'v\d+\.\d+\.\d+', "v$($release.version)" -replace 'eden-[0-9.]+-\d+\.apk', $file -replace 'Build \d+', "Build $($release.build)"
    $size = ($apk.Length / 1MB).ToString('0.0',[cultureinfo]::InvariantCulture)
    $html = $html -replace '<span class="size">[^<]+</span>', "<span class=`"size`">$size MB</span>" -replace '<code id="digest">[^<]*</code>', "<code id=`"digest`">$($release.sha256)</code>"
    $url = "https://github.com/Temake/Eden/releases/download/v$($release.version)/$file"
    if ([regex]::Matches($html,[regex]::Escape($url)).Count -ne 3 -or !$html.Contains($release.sha256)) {throw 'Check the website release links'}
    [IO.File]::WriteAllText($site,$html)
    Write-Output $url
} finally {
    Pop-Location
}
