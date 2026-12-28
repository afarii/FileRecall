# FileRecall Desktop — v0.6.0-beta.1

Windows 10/11 x64. This candidate freezes the existing functionality for course delivery; no new runtime capabilities are introduced by the release preparation.

- [User guide / 中文使用手册](USER-GUIDE.md)
- [Engineering and test record](../docs/course-release-v0.6.0-beta.1.md)
- [Historical v0.4.5 record](../docs/file-recall-v0.4.5-engineering.md)

## Development prerequisites

Node.js 24, npm, Windows PowerShell and the Windows .NET Framework C# compiler for native host and NTFS helper packaging. The installed application includes the Electron runtime.

~~~powershell
# From the repository root
node --test *.test.mjs
cd desktop
npm ci
npm run dev
~~~

For a production-mode preview:

~~~powershell
npm run build
npm start
~~~

Run regression tests and reproducible synthetic benchmark:

~~~powershell
npm test
node bench/ntfs-catalog.mjs
~~~

Create an unsigned Windows x64 installer:

~~~powershell
npm run package:win
$env:FILERECALL_PACKAGED_HOST = (Resolve-Path release/win-unpacked/resources/native/filerecall-host.exe).Path
node --test electron/download-sources.test.cjs
Remove-Item Env:FILERECALL_PACKAGED_HOST
~~~

Output: desktop/release/FileRecall-Setup-0.6.0-beta.1-x64.exe, its block map and latest.yml. GitHub Actions builds the installer, tests the bundled host, generates the matching Chrome extension ZIP and checksums. Do not distribute local data, node_modules, private screenshots, or previously built installers as if they were the current version.

## Architecture

| Component | Responsibility |
| --- | --- |
| React + TypeScript renderer (src/) | Search, result/history views, settings, source review and explicit recovery actions |
| Electron main and preload (electron/main.cjs, preload.cjs) | Narrow IPC API, application lifecycle, file operations, settings, worker coordination |
| NTFS helper (native/NtfsReader.cs), ntfs-service/worker/catalog | UAC-authorized MFT name enumeration and USN tracking; persisted cache and incremental updates |
| Search service/worker, unified-search, filename-search, search-relevance | Bounded candidate lookup, lexical/pinyin ranking and history enrichment off the UI thread |
| indexer/monitor | Authorized-directory scanning, incremental reconciliation, text extraction and historical records |
| native-host/download-sources, Chrome extension | Native Messaging ingestion; separate browser download events and source evidence |
| motw-memory, ntfs-provenance, recycle-restore | Local provenance capture, identity checks, source history and guarded Windows Shell restore |
| smart-query, smart-recovery, semantic-model/worker | Explicit Chinese structured query parsing and optional bounded local semantic matching; normal typing stays on lexical path |

The main application uses the per-user data directory (normally %APPDATA%/filerecall-desktop). The SQLite stores include files.sqlite (authorized files, metadata and text), ntfs-index.sqlite (NTFS names and paths), browser-downloads.sqlite (download events), ntfs-source-links.sqlite (identity-linked source decisions), and motw-memory.sqlite (Windows source observations). Keep these databases private; they are not release assets.

## Native Messaging in development

1. Load the repository's unpacked extension in Chrome; copy its extension ID.
2. From the repository root run:

~~~powershell
.\desktop\native\register-chrome.ps1 -ExtensionId YOUR_EXTENSION_ID
~~~

3. On the extension history page, choose 同步到桌面 and accept the optional permission. The packaged desktop also provides Chrome 设置 to register the connection. A repeated sync updates existing Chrome profile/download identifiers instead of creating duplicates.
4. Search the desktop by filename or source domain. Unknown/candidate sources remain distinct from verified evidence.

## Release and data safety

- Exit via the tray before covering an existing installation. The installer retains per-user app data; verify this behavior on a test profile before distribution. Do not blindly downgrade a database after migration.
- The generic updater reads the GitHub desktop-preview channel, explicitly configured as latest even for beta builds. Build and verify one coherent set of installer, block map and latest.yml; do not publish latest.yml before the referenced assets are uploaded. Preserve prior assets. Release publication is a maintainer action, never an implicit side effect of CI.
- The NTFS helper can see metadata beyond ordinary directory listings after UAC. Full-disk name indexing is not permission bypass for opening or reading file contents. Document content indexing is opt-in and scoped to authorized directories.
- No kernel driver, deleted-sector recovery, cloud file uploads or guaranteed source recovery. Cross-volume moves/copies, missing MOTW, log gaps, unknown Chrome history and identity mismatch can limit recall. Legacy aria2 records persist but active RPC integration was removed.
- The Windows candidate remains unsigned. Use only the trusted repository build and validate its hash.

Use the [manual acceptance matrix](../docs/course-release-v0.6.0-beta.1.md#5-windows-实机验收待执行) before merging and publishing. Automated tests alone do not certify the end-to-end desktop or physical disk performance.
