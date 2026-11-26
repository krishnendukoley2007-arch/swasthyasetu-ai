$ErrorActionPreference = "Stop"

$repoRoot = $PSScriptRoot
$flutterBat = if (Test-Path "C:\flutter\bin\flutter.bat") { "C:\flutter\bin\flutter.bat" } else { "flutter" }

if (-not $env:ANDROID_HOME -and -not $env:ANDROID_SDK_ROOT) {
    $defaultSdk = "C:\Users\krish\AppData\Local\Android\Sdk"
    if (Test-Path -LiteralPath $defaultSdk) {
        $env:ANDROID_HOME = $defaultSdk
        $env:ANDROID_SDK_ROOT = $defaultSdk
    }
}

if (-not $env:ANDROID_HOME -and -not $env:ANDROID_SDK_ROOT) {
    throw "Android SDK is not installed or configured. Install Android Studio / Android SDK + JDK 17, then set ANDROID_HOME."
}

Push-Location $repoRoot
try {
    & $flutterBat build apk --release
    Write-Host "APK ready: $repoRoot\build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor Green
}
finally {
    Pop-Location
}
