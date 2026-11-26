<#
.SYNOPSIS
    Safely archives redundant root APKs, backup PowerPoint decks, and stale bundle zips into ./archive/
.DESCRIPTION
    Non-destructive: moves redundant files instead of deleting anything.
    Supports -WhatIf for dry-run preview before moving files.
    Keeps 'SwasthyaSetu_AI_Final.apk' at the repository root by default.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param()

$ErrorActionPreference = 'Stop'
$rootDir = Split-Path -Parent $PSScriptRoot
$archiveRoot = Join-Path $rootDir 'archive'

$moveRules = @(
    @{ Subdir = 'old_apks'; Patterns = @('app-releasenew.apk', 'SwasthyaSetu-v*.apk', 'SwasthyaSetu_AI.apk', 'swasthyasetu-ai-release.apk', 'swasthyasetu_ai_release.apk') },
    @{ Subdir = 'old_decks'; Patterns = @('*backup*.pptx', 'SIH2026-IDEA-Presentation-Format (1).pptx', 'new updated.pptx', 'new_updated_polished.pptx', 'SMART INDIA HACKATHON 2026.pptx') },
    @{ Subdir = 'zips'; Patterns = @('All in One.zip', 'Important Files.zip', 'Gemini_Pro_Context.zip', 'swasthya-setu-ai.zip') }
)

foreach ($rule in $moveRules) {
    $destDir = Join-Path $archiveRoot $rule.Subdir
    foreach ($pat in $rule.Patterns) {
        Get-ChildItem -Path $rootDir -File -Filter $pat -ErrorAction SilentlyContinue | ForEach-Object {
            if ($PSCmdlet.ShouldProcess($_.FullName, "Move to $destDir")) {
                if (-not (Test-Path $destDir)) {
                    New-Item -ItemType Directory -Path $destDir -Force | Out-Null
                }
                Move-Item -Path $_.FullName -Destination (Join-Path $destDir $_.Name) -Force
                Write-Host "Archived: $($_.Name) -> archive/$($rule.Subdir)/" -ForegroundColor Yellow
            }
        }
    }
}
