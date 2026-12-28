# Run from any directory; use the current checked-out source and its completed installer build.
param(
    [string]$RepositoryRoot = (Join-Path $PSScriptRoot '../..'),
    [string]$OutputDirectory
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $RepositoryRoot).Path
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $root 'desktop/release' }
$out = (Resolve-Path -LiteralPath $OutputDirectory).Path
$version = (Get-Content -LiteralPath (Join-Path $root 'desktop/package.json') -Raw | ConvertFrom-Json).version
if ($version -notmatch '^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$') { throw "Invalid desktop version: $version" }
$exe = "FileRecall-Setup-$version-x64.exe"
$desktopFiles = @($exe, "$exe.blockmap", 'latest.yml')
foreach ($name in $desktopFiles) {
    $path = Join-Path $out $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing build artifact: $path" }
}
$metadata = Get-Content -LiteralPath (Join-Path $out 'latest.yml') -Raw
if ($metadata -notmatch ('(?m)^version:\s*' + [regex]::Escape($version) + '\s*$') -or
    -not $metadata.Contains($exe)) { throw 'latest.yml does not match the installer version.' }
$installerHash = (Get-FileHash -Algorithm SHA512 -LiteralPath (Join-Path $out $exe)).Hash
$sha512 = [Convert]::ToBase64String([Convert]::FromHexString($installerHash))
if (-not $metadata.Contains($sha512)) { throw 'latest.yml SHA-512 does not match the installer.' }
$extensionFiles = @(
    'manifest.json', 'background.js', 'content.js', 'context-matcher.mjs',
    'download-record-store.mjs', 'history.html', 'history.css', 'ui-theme.css',
    'filerecall.svg', 'history.js', 'history-view.mjs', 'history-file-actions.mjs',
    'history-import.mjs', 'desktop-sync.mjs', 'README.md', 'LICENSE'
)
$paths = @($extensionFiles | ForEach-Object {
    $path = Join-Path $root $_
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing extension file: $_" }
    $path
})
$zipName = "FileRecall-Chrome-$version.zip"
$zip = Join-Path $out $zipName
Compress-Archive -LiteralPath $paths -DestinationPath $zip -Force
# Verify the archive contains exactly the intended files, at its root.
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::OpenRead($zip)
try {
    $names = @($archive.Entries | ForEach-Object { $_.FullName })
    if (Compare-Object ($extensionFiles | Sort-Object) ($names | Sort-Object)) {
        throw 'Extension ZIP entry list differs from the runtime allowlist.'
    }
} finally { $archive.Dispose() }
function Write-Checksums([string[]]$names, [string]$destination) {
    $lines = foreach ($name in $names) {
        $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $out $name)).Hash.ToLowerInvariant()
        "$hash  $name"
    }
    $lines | Set-Content -LiteralPath (Join-Path $out $destination) -Encoding ascii
}
Write-Checksums $desktopFiles 'SHA256SUMS.txt'
Write-Checksums @($zipName) 'Chrome-SHA256SUMS.txt'
