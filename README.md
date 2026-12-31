# Filename Randomizer

A lightweight Windows utility that renames all files in a selected folder to random alphanumeric strings (`a`–`z`, `0`–`9`) of a chosen length (16–40 characters, default 32), preserving file extensions.

## Features

- Randomizes filenames in a selected folder to base36 strings (e.g. `k3f7x2q1...4e9z.jpg`)
- **Name length slider** — choose 16–40 characters; the setting is remembered between sessions
- **Recent folders** — the last 3 folders you renamed are listed; click one to reuse it
- **Pin** — keep one folder at the top of the list permanently; recent folders keep rotating underneath it
- **Queue** — collect several folders and rename them together after one confirmation
- **Windows context menu integration** — right-click one or more folders and select "Add to Filename Randomizer" to put them in the queue
- Optional: mark renamed files as hidden after renaming
- Clean uninstall via Add/Remove Programs

## Requirements

- Windows 10 or 11
- .NET Framework 4.8 (included with Windows 10/11)

## Installation

Download `FilenameRandomizer_Setup.exe` from [Releases](../../releases) and run it. Accept the UAC prompt. That's it.

> **Note:** Windows SmartScreen may show a warning on first run because the installer is not code-signed. Click "More info" → "Run anyway." The source code is here if you want to verify it yourself.

## Usage

**From the context menu (recommended):**
Right-click a folder in Windows Explorer → "Add to Filename Randomizer" → the app opens with that folder in the queue. Right-click more folders, or select several at once, and they join the same window. Click **Rename queue**, check the list of folders and file counts, and click OK.

The entry appears on folders, not on files or empty space. On Windows 11 it may not be in the short menu; hold Shift while right-clicking to get the full one.

**Standalone:**
Launch from Start Menu or `Program Files\Filename Randomizer\`. Browse to a folder, click Rename.

**Queue:**
**Add** puts the folder in the box into the queue, **Remove** takes out the selected one and **Clear** empties it. While the queue holds anything, the button reads **Rename queue** and works on the queue only. A folder that fails (for example, a file is open in another program) stays in the queue and the others still finish. The queue is not saved when the app closes.

**Recent folders and Pin:**
Every folder you rename goes to the top of the *Recent folders* list, which keeps the last 3; older ones drop off. Click an entry to load it.

To keep a folder permanently, select it (or browse to it) and click **Pin**. The pinned folder sits at the top of the list marked `[Pinned]`, never ages out, and is what the app opens to on launch. Recent folders keep rotating underneath it. Pinning a different folder moves the old one back into the recent list; **Unpin** does the same for the current one. Browse stays available at all times.

## Warning

Renaming is **immediate and irreversible.** There is no undo. The original filenames are gone. Do not run this on folders containing files whose names matter unless you are sure.

## Building from Source

### Automatic (GitHub Actions)

Every push and pull request is built on a Windows runner by `.github/workflows/build.yml`. Open the run under the **Actions** tab and download:

- `filename-randomizer-exe` — the bare `Filename Randomizer.exe`
- `filename-randomizer-setup` — the Inno Setup installer

To publish a release, bump `AppVersion` in `FilenameRandomizer.iss` (and the versions in `My Project/AssemblyInfo.vb`), commit, then push a matching tag:

```
git tag v1.2.0
git push origin v1.2.0
```

The build also runs `tests/queue-smoke.ps1`, which drives the program on Windows and checks the queue; its screenshots are in `test-screenshots`.

The workflow refuses to publish if the tag and `AppVersion` disagree.

### Local (Visual Studio)

1. Open `Filename Randomizer.sln` in Visual Studio (Community edition is free)
2. Target framework: .NET Framework 4.8
3. Build → Rebuild Solution (Release | x86)
4. Output: `bin\Release\Filename Randomizer.exe`

To build the installer, open `FilenameRandomizer.iss` in [Inno Setup](https://jrsoftware.org/isinfo.php) and Build → Compile. It picks up `bin\Release\Filename Randomizer.exe` relative to the script and writes `Output\FilenameRandomizer_Setup.exe`.

## Version History

**v1.4.0** — Added a folder queue: right-clicked folders collect in one window and are renamed together after a confirmation showing each folder and its file count. The context menu entry is now "Add to Filename Randomizer", and the app runs as a single window. "Mark files as hidden" no longer changes the attributes of Thumbs.db/desktop.ini, and those names are now recognised in any letter case. Every build now tests the queue on Windows.

**v1.3.0** — Replaced the single Pin Folder toggle with a *Recent folders* list (last 3 renamed folders, click to reuse) plus one pinned folder that stays at the top and never ages out; Browse is no longer disabled while pinned. Window widened so paths are readable. The Browse For Folder window now opens as a tall 325×810 column (shrunk to fit smaller screens) and remembers the size you leave it at. Existing pinned/last-used settings migrate automatically. Settings now carry over across version updates (previously each new version started with default settings).

**v1.2.0** — Expanded the character pool from hex (`0`–`9`, `a`–`f`; 16 symbols) to lowercase alphanumeric (`0`–`9`, `a`–`z`; 36 symbols). Name space grows from 16³² ≈ 3.4×10³⁸ to 36³² ≈ 6.3×10⁴⁹ at the same 32-char length. Uppercase excluded because NTFS filenames are case-insensitive. Added a name-length slider (16–40, default 32, persisted in settings). Renaming now regenerates a name if it is already taken instead of aborting the batch. Added GitHub Actions build (exe + installer on every push, Release on `v*` tags), solution file and `app.config`; assembly version synced to 1.2.0.

**v1.1.1** — Fixed off-by-one error in name generation (was producing 33-char names); fixed excluded character (`9` was never selected due to incorrect upper bound); command-line argument support for context menu integration

**v1.1.0** — Replaced broken IniFile dependency with native My.Settings; added Pin Folder feature; last-used path now saves on successful rename rather than on close; fixed dead code path in protected-file message; retargeted to .NET Framework 4.8

**v1.0.1** — Original release by xdpirate (2012)

## License

MIT
