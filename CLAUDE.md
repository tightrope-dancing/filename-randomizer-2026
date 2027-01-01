# Filename Randomizer: notes for working on the code

Windows utility (VB.NET WinForms, .NET Framework 4.8, x86) that renames every file in a folder to a
random name. Renames can't be undone, so safety around *which* files get renamed matters more than
anything else here. `README.md` covers features, usage and version history.

## Where things are

- `MainForm.vb`: all app logic (renaming, queue, recent/pinned folders, settings).
- `MainForm.Designer.vb`: layout, with fixed pixel positions.
- `My Project/ApplicationEvents.vb`: receives folders from later launches (single-instance app).
- `FolderDialogSizer.vb`: hook that sizes the Browse For Folder window, which has no size property.
- `FilenameRandomizer.iss`: Inno Setup installer, including the Explorer right-click entry.
- `tests/queue-smoke.ps1`: drives the built exe on Windows through UI Automation.

## Build and test

- The program only runs on Windows. GitHub Actions (`.github/workflows/build.yml`) builds it, runs the
  queue test and builds the installer on every push. Treat that run as the real check.
- On Linux you can only compile: use a temporary SDK-style project (kept out of the repo) targeting
  `net48` with the `Microsoft.NETFramework.ReferenceAssemblies` package and `<MyType>WindowsForms</MyType>`.
- The queue test finds controls by their `Name`, and its `LayoutProblems` check has a list of them.
  Update both when renaming or adding controls.
- In the test, select list rows with real mouse/keyboard input. Selecting through UI Automation doesn't
  raise `SelectedIndexChanged`.

## Easy to get wrong

- The `.vbproj` is the old style: every new `.vb` file needs its own `<Compile Include="..." />` line.
- `My Project/Application.Designer.vb` and `Application.myapp` hold the same settings; change both. The
  same goes for `Settings.Designer.vb`, `Settings.settings` and `app.config`.
- User settings are stored per assembly version. `MainForm_Load` carries them forward once after an
  update through `UpgradeRequired`; keep that when adding settings.
- Keep the registry key name `RandomizeFilenames` in the installer even though the menu label changed.
  A new key name would leave the old entry behind on upgrade.
- On Windows 11 the right-click entry shows only in the full menu (Shift + right-click). "App extensions"
  needs a signed package.

## Decisions to keep

- Names use `a-z0-9` only. Windows filenames are case-insensitive, so uppercase adds no distinct names.
- `Thumbs.db` and `desktop.ini` are never renamed or hidden, in any letter case.
- The queue is never saved on exit, so a forgotten folder can't be waiting next time.
- Renaming the queue always asks first, with Cancel as the default, and touches only the folders listed
  in that confirmation even if more arrive while it is open.
- A folder that fails stays queued and doesn't stop the others.
- After a queue run the folder box points at a folder that was just renamed, so a stray second click
  does no new damage.

## Releasing

1. Bump `AppVersion` in `FilenameRandomizer.iss` and both versions in `My Project/AssemblyInfo.vb`, and add
   a README version history entry.
2. Merge to `main`, then publish a GitHub release with a new tag `vX.Y.Z` targeting `main`. The `v` is
   required, and the rest must equal `AppVersion` or the release job stops.
3. Leave the release notes blank. The workflow generates them and attaches `FilenameRandomizer_Setup.exe`.
