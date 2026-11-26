$ErrorActionPreference = "Stop"

$repoRoot = $PSScriptRoot
$flutterBat = if (Test-Path "C:\flutter\bin\flutter.bat") { "C:\flutter\bin\flutter.bat" } else { "flutter" }
$exe = Join-Path $repoRoot "build\windows\x64\runner\Release\swasthyasetu_ai.exe"

if (-not (Test-Path -LiteralPath $exe)) {
    Push-Location $repoRoot
    try {
        & $flutterBat build windows --release
    }
    finally {
        Pop-Location
    }
}

Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe)
