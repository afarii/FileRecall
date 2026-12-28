# FileRecall

**Find the file, remember where it came from. · 文件找回与来源记忆**

FileRecall is a local-first Windows file search and recovery assistant, with a companion Chrome extension. It helps you locate files by name, pinyin, contents or remembered download sources, and preserve evidence when a file moves or disappears. It does not recover overwritten disk sectors or guess an unknown download page.

## Desktop v0.6.0-beta.1 — course delivery candidate

- Unified local file search with NTFS MFT enumeration, USN incremental updates, cached indexes and asynchronous search workers.
- Filename, path, pinyin initials/full pinyin, multi-term search, favorites and authorized document content.
- Download history and source evidence from Chrome and Windows Mark-of-the-Web (MOTW), with confirmation and deletion controls.
- Source-linked history and recovery: locate identity-verified moved files, open recorded source links, and request Windows Recycle Bin restoration where eligible.
- Optional on-device semantic search and explicit Chinese natural-language AI recovery using structured filters plus bounded local semantic supplementation.

The desktop release and the Chrome manifest use independent version numbers. The companion extension in this candidate still declares 0.3.0; use the extension from the **same source revision** as the desktop candidate for synchronization.

## Install and verify

- Windows 10/11 x64: download the installer from [Desktop Actions](https://github.com/afarii/FileRecall/actions/workflows/desktop.yml) for this exact revision, or the [preview release](https://github.com/afarii/FileRecall/releases/tag/desktop-preview) once the candidate has been published. The installer is unsigned; verify its version and SHA-256 against the matching build before running it.
- Extract the matching Chrome extension ZIP to a permanent directory and load it unpacked. Desktop and Chrome installation instructions: [中文使用手册](desktop/USER-GUIDE.md).
- Existing preview users: exit the desktop application from its tray before upgrading. Reload the extension in the original directory; do not uninstall it to upgrade.

**Release status:** code and automated Windows CI for this candidate's functional baseline are verified; manual Windows acceptance and publication are separate gates. See [engineering and acceptance record](docs/course-release-v0.6.0-beta.1.md) for exact evidence and open checks. Do not assume a preview-release asset is the candidate until the version matches.

## Chrome extension (manifest version 0.3.0)

- Import Chrome's existing download history on demand, up to 100 records per click. Continue with the next batch;
  existing FileRecall records are preserved and failed records can be retried by restarting the import.
- Confirm or reject candidate sources directly in the detail view. Add or edit a page URL and optional title for unknown
  or rejected sources, and undo manual source decisions to restore the original algorithm judgment.
- Add, edit or clear notes. Search filenames, effective source domains/page titles and notes with case-insensitive substring matching.
- Combine search with source and download status filters; results stay newest first and update automatically.
- Distinguish automatic matches, manually confirmed candidates, manually entered pages, unconfirmed candidates and unknown/rejected sources.
  Manual source decisions and notes are stored separately from the original algorithm evidence.
- Inspect download facts and original source evidence, show a file in its folder, or explicitly open it from the detail view.

## Install or upgrade in Chrome

Use Chrome 123 or later for file opening with error feedback. No package installation or build step is needed.

1. Extract the extension ZIP from the same release build, or download/clone its repository revision into a stable local folder.
2. Open `chrome://extensions`, enable Developer mode, choose **Load unpacked**, and select the folder containing `manifest.json`.
3. Refresh any web pages already open, then click the FileRecall toolbar or extensions-menu icon.
   Import existing Chrome history from the history page, or download a new file to start recording its context.

To upgrade, update the files in the **same folder**, click **Reload** on the existing extension in `chrome://extensions`,
and reopen the history page. Refresh web pages to reload the download context capture script. Accept any permission
prompt for `downloads.open`, which enables the separate **Open file** action. Keep the same browser profile and extension
installation to retain local history; do not uninstall or clear extension storage to upgrade.
Download history, source decisions and notes are retained when reloading the same installation. The desktop connection requests the optional Native Messaging permission only when used.

## Important limits

- History, annotations and notes stay in this browser profile, with no cloud sync or backup service. Search and filters only change the view.
- Import can only retrieve records still kept by Chrome. Imported records initially have unknown sources because past click context
  cannot be recovered; FileRecall does not infer a source from download URLs or referrers.
  Exceptionally large groups sharing the exact same timestamp stop with an explicit pagination error instead of silently skipping history.
- Unconfirmed candidates remain explicitly labeled until a user acts. Manual confirmation does not turn an algorithm candidate into
  an automatic match. Rejected pages are excluded from effective source search; filenames and notes remain searchable.
- File actions require a completed download, its Chrome download record and an accessible local file. FileRecall history survives
  loss of the Chrome record, but files that were moved or deleted are not tracked or downloaded again.
- Chrome's file existence check can lag. **Show in folder** cannot confirm the file manager's result; an accepted open request
  does not confirm that a system application displayed the file. Failures are shown in the detail view, with a recheck option.

## Build and test

Windows, Node.js 24 (recommended) and the Windows .NET Framework C# compiler are required for the full installer build.

~~~powershell
node --test *.test.mjs
cd desktop
npm ci
npm test
node bench/ntfs-catalog.mjs
npm run package:win
~~~

See [desktop developer guide](desktop/README.md), [benchmark documentation](desktop/bench/README-ntfs.md), and [historical v0.4.5 engineering record](docs/file-recall-v0.4.5-engineering.md).

## Privacy and limits

File information, source records and optional document embeddings stay on the device. A UAC-authorized NTFS index may contain names and paths not visible to an ordinary user; opening files and reading their contents still depend on Windows permissions. Do not share index databases or screenshots containing private paths. MOTW is mutable evidence, not an authenticated origin. Missing or unverified sources remain labeled; source links open only on explicit request. Source memory and authorized document indexing have independent controls. Downloads of the optional model and application updates require network access.

The previous Motrix/aria2 dedicated connection has been removed; previously imported records remain searchable. The project is licensed under GPL-3.0-only; see [LICENSE](LICENSE).
