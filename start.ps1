#!/usr/bin/env pwsh
# SwasthyaSetu AI - Quick Start Script (Chrome Demo Mode)

$ErrorActionPreference = "Stop"
$repoRoot = $PSScriptRoot
$flutterBat = if (Test-Path "C:\flutter\bin\flutter.bat") { "C:\flutter\bin\flutter.bat" } else { "flutter" }

Push-Location $repoRoot
try {
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "  SwasthyaSetu AI - Quick Start" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "`n[1/2] Fetching packages..." -ForegroundColor Yellow
    & $flutterBat pub get

    Write-Host "`n[2/2] Launching SwasthyaSetu AI in Chrome..." -ForegroundColor Green
    & $flutterBat run -d chrome
}
finally {
    Pop-Location
}
