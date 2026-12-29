# Only on a disposable GitHub-hosted Windows runner. Never run against a personal installation.
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or -not $IsWindows) {
    throw 'Upgrade smoke test requires a disposable GitHub-hosted Windows runner.'
}
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$version = (Get-Content (Join-Path $root 'desktop/package.json') -Raw | ConvertFrom-Json).version
$installer = Join-Path $root "desktop/release/FileRecall-Setup-$version-x64.exe"
$installPath = Join-Path $env:RUNNER_TEMP 'filerecall-upgrade-smoke'
$profile = Join-Path $env:APPDATA 'filerecall-desktop'
function Get-FileRecallRegistration {
    @(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -like 'FileRecall*' })
}
if ((Test-Path -LiteralPath $installPath) -or (Test-Path -LiteralPath $profile) -or (Get-FileRecallRegistration).Count) {
    throw 'Unexpected pre-existing installation or data on runner; refusing to modify it.'
}
function Install-FileRecall([string]$setup, [string]$expectedVersion) {
    $proc = Start-Process -FilePath $setup -ArgumentList @('/S', "/D=$installPath") -WindowStyle Hidden -Wait -PassThru
    if ($proc.ExitCode -ne 0) { throw "Installer $expectedVersion exited $($proc.ExitCode)" }
    if (-not (Test-Path -LiteralPath (Join-Path $installPath 'FileRecall.exe') -PathType Leaf)) {
        throw "FileRecall.exe missing after install $expectedVersion"
    }
    $registration = @(Get-FileRecallRegistration | Where-Object { $_.DisplayVersion -eq $expectedVersion })
    if ($registration.Count -ne 1 -or -not $registration[0].UninstallString) {
        throw "Missing or ambiguous uninstall registration for $expectedVersion"
    }
    Write-Host "Installed $expectedVersion (registered)"
}
# Use the last published desktop preview as a real previous-version installer.
$previous = Join-Path $env:RUNNER_TEMP 'FileRecall-Setup-0.4.7-x64.exe'
Invoke-WebRequest -Uri 'https://github.com/afarii/FileRecall/releases/download/desktop-preview/FileRecall-Setup-0.4.7-x64.exe' -OutFile $previous
$expected = '90b5096adf774078b31862fab8872ab690f0517f1abab6a259239c58b0aff63c'
if ((Get-FileHash -LiteralPath $previous -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) {
    throw 'Previous installer SHA-256 mismatch.'
}
Install-FileRecall $previous '0.4.7'
New-Item -ItemType Directory -Path $profile -Force | Out-Null
$marker = Join-Path $profile 'upgrade-smoke-marker.txt'
'synthetic upgrade fixture' | Set-Content -LiteralPath $marker
$markerHash = (Get-FileHash -LiteralPath $marker -Algorithm SHA256).Hash
Install-FileRecall $installer $version
if ((Get-FileHash -LiteralPath $marker -Algorithm SHA256).Hash -ne $markerHash) { throw 'Upgrade removed or modified user-data marker' }
# Also cover same-version reinstall, the reported beta.1 scenario.
Install-FileRecall $installer $version
if ((Get-FileHash -LiteralPath $marker -Algorithm SHA256).Hash -ne $markerHash) { throw 'Reinstall removed or modified user-data marker' }
$actual = (Get-FileHash -LiteralPath (Join-Path $installPath 'FileRecall.exe') -Algorithm SHA256).Hash
$built = (Get-FileHash -LiteralPath (Join-Path $root 'desktop/release/win-unpacked/FileRecall.exe') -Algorithm SHA256).Hash
if ($actual -ne $built) { throw 'Installed executable does not match the current build' }
Write-Host 'Fresh install, previous-version upgrade, same-version reinstall, registration and synthetic data preservation passed.'
# The runner is disposable; do not uninstall or remove unrelated data.
