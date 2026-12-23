# Run from PowerShell with Flutter stable installed. Re-running preserves platform edits.
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    Get-Command flutter -ErrorAction Stop | Out-Null
    if (!(Test-Path -LiteralPath android/gradlew.bat)) {
        $scratch = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
        flutter create --no-pub --platforms=android --org dev.edenpreview --project-name eden --android-language kotlin $scratch
        if ($LASTEXITCODE -ne 0) { throw 'Flutter could not create the Android host.' }
        $hostDir = Join-Path $scratch 'android'
        Get-ChildItem -LiteralPath $hostDir -File -Recurse -Force | ForEach-Object {
            $relative = $_.FullName.Substring($hostDir.Length + 1)
            $target = Join-Path "$PSScriptRoot\android" $relative
            if (!(Test-Path -LiteralPath $target)) {
                New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
                Copy-Item -LiteralPath $_.FullName -Destination $target
            }
        }
        $gradle = "$PSScriptRoot\android\app\build.gradle.kts"
        $source = [IO.File]::ReadAllText($gradle).Replace('minSdk = flutter.minSdkVersion','minSdk = 29')
        [IO.File]::WriteAllText($gradle, $source)
    }
    $fontDirectory = New-Item -ItemType Directory -Force -Path assets/fonts
    foreach ($family in @('HankenGrotesk','PlayfairDisplay')) {
        $url = "https://raw.githubusercontent.com/google/fonts/main/ofl/$($family.ToLowerInvariant())"
        foreach ($remote in @('OFL.txt', "$family%5Bwght%5D.ttf")) {
            $name = if ($remote -eq 'OFL.txt') { "$family-OFL.txt" } else { "$family.ttf" }
            $destination = Join-Path $fontDirectory.FullName $name
            if (!(Test-Path -LiteralPath $destination)) {
                Invoke-WebRequest -UseBasicParsing -Uri "$url/$remote" -OutFile "$destination.part"
                Move-Item -LiteralPath "$destination.part" -Destination $destination
            }
        }
    }
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'Could not resolve Flutter dependencies.' }
    flutter analyze
    if ($LASTEXITCODE -ne 0) { throw 'Flutter analysis failed.' }
    flutter test
    if ($LASTEXITCODE -ne 0) { throw 'Flutter tests failed.' }
} finally {
    Pop-Location
}
