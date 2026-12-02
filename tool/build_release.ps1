<#
.SYNOPSIS
  Builds hardened Android release artifacts for Masrofy on Windows.

.EXAMPLE
  ./tool/build_release.ps1            # Play Store app bundle (.aab)
  ./tool/build_release.ps1 -Target apk

  Every build is obfuscated; Dart debug symbols go to
  build/symbols/<target>/<version>. Archive them for every shipped release
  (outside git) to read stack traces from "Export diagnostics".
#>
param(
  [ValidateSet('android', 'apk')]
  [string]$Target = 'android'
)

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

$versionLine = Select-String -Path pubspec.yaml -Pattern '^version:' | Select-Object -First 1
$version = ($versionLine.Line -split '\s+')[1]
$symbols = "build/symbols/$Target/$version"

function Invoke-Step([string]$Command, [string[]]$Arguments) {
  # Windows PowerShell turns a native tool's stderr (e.g. Flutter's Kotlin
  # plugin warning) into a terminating error when output is redirected.
  # Success is decided by the exit code alone.
  $previous = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    & $Command @Arguments
  } finally {
    $ErrorActionPreference = $previous
  }
  if ($LASTEXITCODE -ne 0) { throw "$Command $($Arguments -join ' ') failed ($LASTEXITCODE)" }
}

Invoke-Step flutter @('pub', 'get')
Invoke-Step dart @('format', '--output=none', '--set-exit-if-changed', 'lib', 'test', 'integration_test')
Invoke-Step flutter @('analyze', '--fatal-infos')
Invoke-Step flutter @('test')

$common = @('--release', '--obfuscate', "--split-debug-info=$symbols", "--dart-define=MASROFY_VERSION=$version")
if ($Target -eq 'android') {
  Invoke-Step flutter (@('build', 'appbundle') + $common)
  Write-Host 'AAB: build/app/outputs/bundle/release/app-release.aab'
} else {
  Invoke-Step flutter (@('build', 'apk') + $common)
  Write-Host 'APK: build/app/outputs/flutter-apk/app-release.apk'
}
Write-Host "Debug symbols: $symbols (archive them, do not commit)"
