# Drives the built program on Windows and checks the folder queue end to end.
# Run with Windows PowerShell:  powershell -File tests\queue-smoke.ps1
param(
    [string]$Exe = "bin\Release\Filename Randomizer.exe",
    [string]$ScreenshotDir = "test-output"
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, WindowsBase, System.Drawing, System.Windows.Forms
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class Win {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint x, uint y, uint data, UIntPtr extra);
}
'@
$Title = 'Filename Randomizer'
$BM_CLICK = 0xF5; $WM_COMMAND = 0x111; $WM_CLOSE = 0x10; $IDOK = 1; $IDCANCEL = 2
$Exe = (Resolve-Path $Exe).Path
New-Item -ItemType Directory -Force $ScreenshotDir | Out-Null
$script:failed = 0

function Check($name, $ok, $detail) {
    if ($ok) { Write-Host "PASS $name" } else { Write-Host "FAIL $name  [$detail]"; $script:failed++ }
}
function WaitFor($what, [scriptblock]$test, $seconds = 20) {
    $end = (Get-Date).AddSeconds($seconds)
    do { $r = & $test; if ($r) { return $r }; Start-Sleep -Milliseconds 150 } while ((Get-Date) -lt $end)
    Shot 'timeout'; throw "Timed out waiting for $what"
}
function Shot($name) {
    $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bmp = New-Object Drawing.Bitmap $b.Width, $b.Height
    $g = [Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size)
    $bmp.Save((Join-Path (Resolve-Path $ScreenshotDir) "$name.png")); $g.Dispose(); $bmp.Dispose()
}
function App { @(Get-Process -Name $Title -ErrorAction SilentlyContinue) }
function MainWindow {
    $p = App | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
    if ($p) {
        $c = New-Object Windows.Automation.AndCondition @(
            (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::ProcessIdProperty), $p.Id),
            (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::AutomationIdProperty), 'MainForm'))
        [Windows.Automation.AutomationElement]::RootElement.FindFirst('Children', $c)
    }
}
function Control($id) {
    $c = New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::AutomationIdProperty), $id
    (MainWindow).FindFirst('Descendants', $c)
}
function QueueItems {
    @((Control 'queueListBox').FindAll('Children', (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::ControlTypeProperty), ([Windows.Automation.ControlType]::ListItem))))
}
function QueueNames { @(QueueItems | ForEach-Object { Split-Path $_.Current.Name -Leaf } | Sort-Object) }
function Click($id) { [Win]::PostMessage([IntPtr](Control $id).Current.NativeWindowHandle, $BM_CLICK, 0, 0) | Out-Null }
function MouseClick($element) {
    $r = $element.Current.BoundingRectangle
    [Win]::SetCursorPos([int]($r.X + 20), [int]($r.Y + 8)) | Out-Null
    [Win]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); [Win]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 300
}
# Every control inside the window, none on top of another, and each button wide enough for its text.
function LayoutProblems {
    $ids = 'directoryNameTextBox','browseButton','folderListLabel','folderListBox','pinButton','queueListLabel','queueListBox',
           'queueAddButton','queueRemoveButton','queueClearButton','hideFilesCheckBox','lengthLabel','lengthTrackBar','renameButton'
    $win = (MainWindow).Current.BoundingRectangle
    $boxes = @{}
    foreach ($id in $ids) { $boxes[$id] = (Control $id).Current.BoundingRectangle; if (-not $win.Contains($boxes[$id])) { "$id outside window" } }
    for ($i = 0; $i -lt $ids.Count; $i++) { for ($j = $i + 1; $j -lt $ids.Count; $j++) {
        $o = [Windows.Rect]::Intersect($boxes[$ids[$i]], $boxes[$ids[$j]])
        if (-not $o.IsEmpty -and $o.Width -gt 0 -and $o.Height -gt 0) { "$($ids[$i]) overlaps $($ids[$j])" } } }
    $font = New-Object Drawing.Font 'Microsoft Sans Serif', 8.25
    foreach ($id in $ids -like '*Button') {
        $need = [Windows.Forms.TextRenderer]::MeasureText((Control $id).Current.Name, $font).Width + 6
        if ($need -gt $boxes[$id].Width) { "$id text needs $need px" } }
}
function Dialog { WaitFor 'a message box' { $h = [Win]::FindWindow('#32770', $Title); if ($h -ne [IntPtr]::Zero) { $h } } }
function DialogText($h) {
    $c = New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::ControlTypeProperty), ([Windows.Automation.ControlType]::Text)
    (@([Windows.Automation.AutomationElement]::FromHandle($h).FindAll('Descendants', $c)) | ForEach-Object { $_.Current.Name }) -join "`n"
}
function DialogGone { WaitFor 'the message box to close' { [Win]::FindWindow('#32770', $Title) -eq [IntPtr]::Zero } | Out-Null }
function Files($n) { @(Get-ChildItem -Force -File (Join-Path $root $n) | ForEach-Object Name | Sort-Object) }
function Untouched($n) { (Files $n) -join ',' -eq 'one.txt,two.jpg' }
function Randomized($n) { $f = Files $n; $f.Count -eq 2 -and @($f | Where-Object { $_ -match '^[a-z0-9]{32}\.(txt|jpg)$' }).Count -eq 2 }
function Launch($n) { Start-Process $Exe -ArgumentList ('"' + (Join-Path $root $n) + '"') }

$root = Join-Path ([IO.Path]::GetTempPath()) "queue smoke $PID"
$all = 1..14 | ForEach-Object { 'folder {0:00}' -f $_ }
foreach ($n in $all) {
    New-Item -ItemType Directory (Join-Path $root $n) | Out-Null
    Set-Content (Join-Path $root "$n\one.txt") 'x'; Set-Content (Join-Path $root "$n\two.jpg") 'x'
}
$ini = Join-Path $root 'folder 02\Desktop.ini'
Set-Content $ini 'x'; [IO.File]::SetAttributes($ini, 'Hidden, System')
$lock = $null

try {
    # Selecting 12 folders in Explorer starts 12 copies at once, before any window exists.
    $burst = $all[0..11]
    foreach ($n in $burst) { Launch $n }
    WaitFor 'the window' { MainWindow } 40 | Out-Null
    try { WaitFor 'all 12 folders to queue' { (QueueItems).Count -eq 12 } | Out-Null } catch { }
    Check 'burst of 12 launches queues all 12' (((QueueNames) -join ',') -eq ($burst -join ',')) ((QueueNames) -join ',')
    WaitFor 'extra copies to exit' { (App).Count -eq 1 } | Out-Null
    Check 'one window only' ((App).Count -eq 1) (App).Count

    Launch 'folder 01'; Start-Sleep 3
    Check 'same folder is not queued twice' ((QueueItems).Count -eq 12) (QueueItems).Count
    Check 'label shows the count' ((Control 'queueListLabel').Current.Name -match '12') (Control 'queueListLabel').Current.Name
    Check 'button says Rename queue' ((Control 'renameButton').Current.Name -eq 'Rename queue') (Control 'renameButton').Current.Name

    $layout = @(LayoutProblems)
    Check 'layout: nothing overlaps or is cut off' ($layout.Count -eq 0) ($layout -join '; ')

    # Real mouse and keyboard input: selecting through UI Automation doesn't raise the selection event.
    [Win]::SetForegroundWindow([IntPtr](MainWindow).Current.NativeWindowHandle) | Out-Null
    MouseClick (Control 'queueListBox')
    foreach ($i in 1..12) {
        $sel = (Control 'queueListBox').GetCurrentPattern([Windows.Automation.SelectionPattern]::Pattern).Current.GetSelection()
        if ($sel -and $sel[0].Current.Name -like '*folder 12') { break }
        [Windows.Forms.SendKeys]::SendWait('{DOWN}'); Start-Sleep -Milliseconds 100
    }
    WaitFor 'Remove to enable' { (Control 'queueRemoveButton').Current.IsEnabled } | Out-Null
    Shot 'queue'
    Click 'queueRemoveButton'
    WaitFor 'removal' { (QueueItems).Count -eq 11 } | Out-Null
    Check 'Remove takes out the selected folder' ((QueueNames) -notcontains 'folder 12') ((QueueNames) -join ',')

    Click 'renameButton'
    $d = Dialog; $text = DialogText $d; Shot 'confirm'
    Check 'confirmation gives the totals' ($text -match 'Rename 22 files in 11 folders\? This can''t be undone') $text
    [Win]::PostMessage($d, $WM_COMMAND, $IDCANCEL, 0) | Out-Null; DialogGone
    Check 'Cancel renames nothing' (@($all | Where-Object { $_ -ne 'folder 02' -and -not (Untouched $_) }).Count -eq 0) 'files changed'
    Check 'Cancel keeps the queue' ((QueueItems).Count -eq 11) (QueueItems).Count

    # One file held open by another program, and one folder arriving while the confirmation is up.
    $lock = [IO.File]::Open((Join-Path $root 'folder 03\one.txt'), 'Open', 'Read', 'None')
    Click 'renameButton'; $d = Dialog
    Launch 'folder 13'
    WaitFor 'the late folder' { (QueueItems).Count -eq 12 } | Out-Null
    [Win]::PostMessage($d, $WM_COMMAND, $IDOK, 0) | Out-Null
    WaitFor 'the summary' { $h = [Win]::FindWindow('#32770', $Title); $h -ne [IntPtr]::Zero -and $h -ne $d } | Out-Null
    $d = Dialog; $text = DialogText $d; Shot 'summary'
    Check 'summary reports the failed folder' ($text -match 'Finished 10 of 11 folders' -and $text -match 'folder 03') $text
    [Win]::PostMessage($d, $WM_CLOSE, 0, 0) | Out-Null; DialogGone

    $good = $burst | Where-Object { $_ -notin 'folder 02', 'folder 03', 'folder 12' }
    Check 'other folders renamed' (@($good | Where-Object { -not (Randomized $_) }).Count -eq 0) 'some were not'
    $f2 = Files 'folder 02'
    Check 'Desktop.ini left alone' ($f2 -contains 'Desktop.ini' -and $f2.Count -eq 3 -and $f2 -notcontains 'one.txt' -and ([IO.File]::GetAttributes($ini) -band [IO.FileAttributes]::System)) ($f2 -join ',')
    Check 'removed folder untouched' (Untouched 'folder 12') ((Files 'folder 12') -join ',')
    Check 'folder added during confirmation untouched' (Untouched 'folder 13') ((Files 'folder 13') -join ',')
    Check 'failed and late folders still queued' (((QueueNames) -join ',') -eq 'folder 03,folder 13') ((QueueNames) -join ',')
    Check 'Recent folders holds 3' ((Control 'folderListBox').FindAll('Children', (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::ControlTypeProperty), ([Windows.Automation.ControlType]::ListItem))).Count -eq 3) ''

    $lock.Dispose(); $lock = $null
    Click 'queueClearButton'
    WaitFor 'clear' { (QueueItems).Count -eq 0 } | Out-Null
    Check 'Clear restores the single-folder button' ((Control 'renameButton').Current.Name -eq 'Rename!') (Control 'renameButton').Current.Name

    # The queue must not survive a restart.
    Launch 'folder 14'
    WaitFor 'folder 14' { (QueueItems).Count -eq 1 } | Out-Null
    (App)[0].CloseMainWindow() | Out-Null
    WaitFor 'exit' { (App).Count -eq 0 } | Out-Null
    Start-Process $Exe
    WaitFor 'the window again' { MainWindow } | Out-Null; Start-Sleep 1
    Check 'queue is empty after a restart' ((QueueItems).Count -eq 0) (QueueItems).Count
    Shot 'restarted'
    Check 'folder 14 untouched' (Untouched 'folder 14') ((Files 'folder 14') -join ',')
}
finally {
    if ($lock) { $lock.Dispose() }
    App | Stop-Process -Force
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
if ($script:failed) { throw "$($script:failed) check(s) failed" }
Write-Host 'All checks passed'
