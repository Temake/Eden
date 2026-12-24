param([int]$BuildNumber = 10)
$ErrorActionPreference = 'Stop'
$root = Join-Path $env:LOCALAPPDATA 'EdenPreviewSigning'
$key = Join-Path $root 'eden.p12'
$secret = Join-Path $root 'password.dpapi'
New-Item -ItemType Directory -Force -Path $root | Out-Null
if (!(Test-Path $secret)) {
    if (Test-Path $key) { throw 'Recover the original password to preserve upgrade compatibility.' }
    $bytes = New-Object byte[] 36
    $generator = [Security.Cryptography.RandomNumberGenerator]::Create()
    $generator.GetBytes($bytes)
    $generator.Dispose()
    $password = ConvertTo-SecureString ([Convert]::ToBase64String($bytes)) -AsPlainText -Force
    ConvertFrom-SecureString $password | Set-Content -Encoding Ascii -LiteralPath $secret
}
$secure = ConvertTo-SecureString (Get-Content -LiteralPath $secret -Raw).Trim()
$env:EDEN_STORE_PASSWORD = [Net.NetworkCredential]::new('', $secure).Password
$env:EDEN_KEYSTORE = $key
Push-Location $PSScriptRoot
try {
    if (!(Test-Path $key)) {
        keytool.exe -genkeypair -keystore $key -storetype PKCS12 -alias eden -storepass:env EDEN_STORE_PASSWORD -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=Eden Private Preview'
        if ($LASTEXITCODE -ne 0) {throw 'Preview signing setup failed'}
    }
    flutter build apk --release --no-pub --build-number=$BuildNumber
    if ($LASTEXITCODE -ne 0) {throw 'APK build failed'}
    $apk = Get-Item 'build/app/outputs/flutter-apk/app-release.apk'
    $tools = Join-Path $env:ANDROID_HOME 'build-tools\36.0.0'
    & "$tools\apksigner.bat" verify --verbose --print-certs $apk.FullName
    if ($LASTEXITCODE -ne 0) {throw 'APK signature verification failed'}
    $package = & "$tools\aapt.exe" dump badging $apk.FullName | Select-String -Pattern '^package:' | Select-Object -First 1
    if ($package -notmatch "name='dev.edenpreview.eden' versionCode='(\d+)' versionName='([^']+)'") { throw 'Unexpected Android package' }
    $versionCode = $Matches[1]
    $version = $Matches[2]
    $directory = Join-Path $PSScriptRoot '../staging'
    $name = "eden-$version-$versionCode.apk"
    $checksum = (Get-FileHash -Algorithm SHA256 $apk.FullName).Hash
    $target = Join-Path $directory $name
    if ((Test-Path $target) -and (Get-FileHash $target).Hash -ne $checksum) {
        throw 'This version code already exists. Supply a higher BuildNumber.'
    }
    Copy-Item -LiteralPath $apk.FullName -Destination $target
    if ((Get-FileHash $target).Hash -ne $checksum) {throw 'Copy verification failed'}
    $metadata = [ordered]@{
        file=$name
        version=$version
        build=$versionCode
        size=[math]::Round($apk.Length / 1MB,1)
        sha256=$checksum
    } | ConvertTo-Json -Compress
    $manifest = Join-Path $directory 'release.js'
    [IO.File]::WriteAllText("$manifest.tmp", "window.edenRelease = $metadata;")
    Move-Item -LiteralPath "$manifest.tmp" -Destination $manifest -Force
    Write-Output $target
} finally {
    Remove-Item Env:EDEN_STORE_PASSWORD -ErrorAction SilentlyContinue
    Remove-Item Env:EDEN_KEYSTORE -ErrorAction SilentlyContinue
    Pop-Location
}
