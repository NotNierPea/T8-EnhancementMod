<#
HUD screenshots of every HUD style (BO4's own, Enhancement, BO3, BO2, IW) for the HUD menu's previews.

A match per style (the user: luiReload never rebuilds the HUD in a match): the style set in EnhancementMain.json, the game
booted into a quickstart match, its HUD checked by the line it logs, hudshots.gsc hotloaded (it stages the match: round
20, score, perks, specialist ready, power-ups running, no zombies, a fixed view), its log markers followed: each
screenshot through the client's test bridge (project-bo4-cmd.txt -> shield_screenshot), then the game closed.
Per style: <style>_base (power-up timers), _points (score popups), _maxammo (the notice), _round (the round change).
make_previews.py then makes the menu's previews from them.

  .\run_hudshots.ps1                     all five, a match each
  .\run_hudshots.ps1 -Styles bo2,iw      some of them
  .\run_hudshots.ps1 -Attach -Styles iw  the game already in a match with that HUD: no launch, no config changes
Needs: shield-client with the test bridge (imgui_overlay.cpp), C:\t7compiler\DebugCompiler.exe, the game window visible
(a minimized game presents no frames). The configs it changes (project-bo4.json's quickstart, EnhancementMain.json) are
restored at the end, from *.hudshots.bak beside them.
#>
param(
    [string[]] $Styles = @('bo4', 'enh', 'bo3', 'bo2', 'iw'),
    [string] $Out = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) ('hud_shots\' + (Get-Date -Format 'yyyyMMdd_HHmmss'))),
    [string] $Map = 'zm_giant',
    # x y z pitch yaw: zm_giant's teleporter yard (the user's IW shot, 2026-12-12); '' = where the player spawns
    [string] $Position = '-40.92 196.45 93.12 0 92.83',
    [switch] $Attach,
    # leave the debug info and the zombie counter as they're set
    [switch] $KeepOverlays,
    [switch] $LeaveRunning,
    [string] $GameDir = 'C:\Program Files (x86)\Call of Duty Black Ops 4'
)
$ErrorActionPreference = 'Stop'

$Game = $GameDir
$Exe = Join-Path $Game 'BlackOps4.exe'
$Log = Join-Path $Game 'project-bo4.log'
$CmdFile = Join-Path $Game 'project-bo4-cmd.txt'
$Config = Join-Path $Game 'project-bo4.json'
$EnhJson = Join-Path $Game 'project-bo4\saved\server\EnhancementMain.json'
$HotloadDir = Join-Path $Game 'project-bo4\hudshots'
$Hotload = 'project-bo4/hudshots/compiled.gscc'
$Compiler = 'C:\t7compiler\DebugCompiler.exe'
$Source = Join-Path $PSScriptRoot 'hudshots.gsc.txt'

# a style: its EnhancementMain.json settings, and the line its HUD logs once built (BO4's own logs only T8HudMain's)
$StyleInfo = @{
    bo4 = @{ AltHud = 0; Style = $null; Loaded = $null }
    enh = @{ AltHud = 1; Style = 0; Loaded = 'Loaded Alternative HUDS!' }
    bo3 = @{ AltHud = 1; Style = 1; Loaded = "Loaded BO3's HUD!" }
    bo2 = @{ AltHud = 1; Style = 2; Loaded = "Loaded BO2's HUD!" }
    iw  = @{ AltHud = 1; Style = 3; Loaded = "Loaded Infinite Warfare's HUD!" }
}
$HudBuilt = 'Loading Enhancement Huds'
$Fails = 'Script Error|Unknown import|Bad scriptparsetree|Can''t read scriptparsetree|COM ERROR'

# (powershell -File passes "bo2,iw" as one string)
$Styles = @($Styles | ForEach-Object { $_ -split '[,\s]+' } | Where-Object { $_ })
foreach ($s in $Styles) {
    if (-not $StyleInfo.ContainsKey($s)) { throw "unknown style '$s' (bo4, enh, bo3, bo2, iw)" }
}
if ($Attach -and $Styles.Count -ne 1) { throw '-Attach takes the one style the match shows: -Styles <it>' }
# (the console splits a command at spaces: the screenshot path can't have any)
if ($Out -match '\s') { throw "-Out can't have spaces: $Out" }
New-Item -ItemType Directory -Force -Path $Out | Out-Null

#------------------------ the game's log, read as it grows

$script:LogPos = 0
$script:LogHead = ''
$script:GameProc = $null
$script:Queue = New-Object System.Collections.Generic.Queue[string]

# the log's first bytes: its first line's time (the game renames the log to .old at its start and makes a new one, which
# Windows gives the old one's creation time: the head tells them apart)
function Get-LogHead($Stream) {
    $null = $Stream.Seek(0, 'Begin')
    $bytes = New-Object byte[] 64
    $n = $Stream.Read($bytes, 0, 64)
    return [System.Text.Encoding]::ASCII.GetString($bytes, 0, $n)
}

function Open-Log {
    if (-not (Test-Path $Log)) { return $null }
    try { return [System.IO.File]::Open($Log, 'Open', 'Read', 'ReadWrite, Delete') } catch { return $null }
}

# from here on: what's already in the log is never read (an earlier run's markers)
function Reset-LogReader {
    $script:Queue.Clear()
    $script:LogPos = 0
    $script:LogHead = ''
    $fs = Open-Log
    if ($fs) {
        try {
            $script:LogHead = Get-LogHead $fs
            $script:LogPos = $fs.Length
        } finally {
            $fs.Dispose()
        }
    }
}

function Read-NewLines {
    $fs = Open-Log
    if (-not $fs) { return }
    try {
        # (a new log: its head isn't the one read before, or it's shorter than where reading got to)
        $head = Get-LogHead $fs
        $known = $script:LogHead
        if ($head.Length -lt $known.Length -or $head.Substring(0, $known.Length) -ne $known -or $fs.Length -lt $script:LogPos) {
            $script:LogPos = 0
        }
        $script:LogHead = $head
        $length = $fs.Length
        if ($length -le $script:LogPos) { return }
        $null = $fs.Seek($script:LogPos, 'Begin')
        $buffer = New-Object byte[] ($length - $script:LogPos)
        $read = $fs.Read($buffer, 0, $buffer.Length)
    } finally {
        $fs.Dispose()
    }
    # (whole lines only: a partial last one is read the next time)
    if ($read -le 0) { return }
    $end = [Array]::LastIndexOf($buffer, [byte]10, $read - 1)
    if ($end -lt 0) { return }
    $script:LogPos += $end + 1
    $text = [System.Text.Encoding]::UTF8.GetString($buffer, 0, $end + 1)
    foreach ($line in ($text -split "`r?`n")) {
        if ($line) { $script:Queue.Enqueue($line) }
    }
}

# the next line matching $Pattern (lines before it are dropped); a script error stops the run
function Wait-Log([string] $Pattern, [int] $Seconds, [string] $What) {
    $deadline = (Get-Date).AddSeconds($Seconds)
    while ($true) {
        while ($script:Queue.Count -gt 0) {
            $line = $script:Queue.Dequeue()
            if ($line -match '\^3hudshots: (.*)') { Write-Warning $Matches[1] }
            if ($line -match $Fails) { throw "the game logged: $line" }
            if ($line -match $Pattern) { return $Matches }
        }
        if ((Get-Date) -gt $deadline) { throw "timed out after $Seconds s waiting for $What" }
        Start-Sleep -Milliseconds 150
        Read-NewLines
    }
}

#------------------------ the test bridge

function Send-Cmd([string[]] $Lines) {
    $deadline = (Get-Date).AddSeconds(10)
    while ((Test-Path $CmdFile) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 100 }
    if (Test-Path $CmdFile) { throw "the game isn't reading $CmdFile (a client build without the test bridge?)" }
    # (written as another name, then renamed: the game never reads half a file)
    $tmp = "$CmdFile.tmp"
    [System.IO.File]::WriteAllLines($tmp, $Lines)
    Move-Item -LiteralPath $tmp -Destination $CmdFile
    foreach ($line in $Lines) { Write-Host "  > $line" -ForegroundColor DarkGray }
}

function Save-Shot([string] $Name) {
    $file = Join-Path $Out ($Name + '.png')
    Send-Cmd @("shield_screenshot $file")
    $null = Wait-Log ('\[shot\] (saved|couldn|back buffer|no back)') 20 "the screenshot $Name"
    if (-not (Test-Path $file)) { throw "the screenshot $Name wasn't saved (the game minimized?)" }
    Write-Host "  shot $file" -ForegroundColor Green
}

#------------------------ configs (backed up, restored at the end)

$script:Backups = @()

function Backup-File([string] $Path) {
    $bak = "$Path.hudshots.bak"
    if (Test-Path $bak) { throw "$bak exists: an earlier run's? Put it back over $(Split-Path $Path -Leaf) (or delete it), then run again" }
    Copy-Item -LiteralPath $Path -Destination $bak
    $script:Backups += $Path
}

function Restore-Files {
    foreach ($path in $script:Backups) {
        $bak = "$path.hudshots.bak"
        if (Test-Path $bak) {
            Copy-Item -LiteralPath $bak -Destination $path -Force
            Remove-Item -LiteralPath $bak
            Write-Host "restored $path"
        }
    }
    $script:Backups = @()
}

function Set-JsonKeys([string] $Path, [hashtable] $Keys, [string] $Section) {
    $json = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    $target = $json
    if ($Section) {
        if (-not $json.PSObject.Properties[$Section]) { $json | Add-Member -NotePropertyName $Section -NotePropertyValue ([pscustomobject]@{}) }
        $target = $json.$Section
    }
    foreach ($key in $Keys.Keys) {
        if ($target.PSObject.Properties[$key]) { $target.$key = $Keys[$key] }
        else { $target | Add-Member -NotePropertyName $key -NotePropertyValue $Keys[$key] }
    }
    [System.IO.File]::WriteAllText($Path, ($json | ConvertTo-Json -Depth 32))
}

#------------------------ the match

function Compile-Script {
    $temp = Join-Path $env:TEMP 'hudshots_build'
    if (Test-Path $temp) { Remove-Item -Recurse -Force $temp }
    New-Item -ItemType Directory -Force -Path (Join-Path $temp 'scripts') | Out-Null
    Copy-Item -LiteralPath $Source -Destination (Join-Path $temp 'scripts\hudshots.gsc')
    # (no dll options: a plain compiled.gscc, what hotload reads)
    [System.IO.File]::WriteAllLines((Join-Path $temp 'gsc.conf'), @('game=T8', 'script=scripts\zm_common\load.gsc'))
    Push-Location $temp
    try {
        & $Compiler --compile --noupdate | Out-Host
    } finally {
        Pop-Location
    }
    $built = Join-Path $temp 'compiled.gscc'
    if (-not (Test-Path $built)) { throw "hudshots.gsc didn't compile (see the compiler's output above)" }
    New-Item -ItemType Directory -Force -Path $HotloadDir | Out-Null
    Copy-Item -LiteralPath $built -Destination (Join-Path $HotloadDir 'compiled.gscc') -Force
}

function Start-Match([string] $Style) {
    if (Get-Process BlackOps4 -ErrorAction SilentlyContinue) { throw 'the game is running: close it first (or -Attach while in a match)' }
    Reset-LogReader
    Write-Host "launching $Map (quickstart) with the $Style HUD..." -ForegroundColor Cyan
    $script:GameProc = Start-Process -FilePath $Exe -ArgumentList '-quickstart' -WorkingDirectory $Game -PassThru
    $null = Wait-Log $HudBuilt 600 'the match (its HUD)'
    Confirm-Style $Style
    Start-Sleep -Seconds 6
}

# the HUD that was built is the style's: its own line (BO4's: none of theirs)
function Confirm-Style([string] $Style) {
    $expected = $StyleInfo[$Style].Loaded
    try {
        $m = Wait-Log "Enhancement LUA Debug: (Loaded [^`r`n]*HUDS?!)" 8 "the $Style HUD's line"
        $got = $m[1]
    } catch {
        if ("$_" -like 'the game logged*') { throw }
        $got = $null
    }
    if ($got -ne $expected) {
        $shown = if ($got) { $got } else { "BO4's own HUD (no style line)" }
        throw "the $Style HUD wasn't built: the match shows $shown (EnhancementMain.json's AltHud settings not read?)"
    }
}

# (only the game this run started, by its process)
function Stop-Match([bool] $Last) {
    if ($LeaveRunning -and $Last) { return }
    $proc = $script:GameProc
    $script:GameProc = $null
    if ($proc -and -not $proc.HasExited) {
        $proc.Kill()
        $null = $proc.WaitForExit(30000)
    }
    Start-Sleep -Seconds 3
}

# hudshots.gsc's steps until its "done" (its style step needs nothing: the match has the style)
function Run-Steps([string] $Style) {
    Send-Cmd @('set hudshots_go 0', "set hudshots_styles $Style", "set hudshots_pos `"$Position`"", "hotload $Hotload")
    $null = Wait-Log 'hudshots: ready' 90 'hudshots.gsc to start (hotloaded?)'
    while ($true) {
        $m = Wait-Log 'hudshots: (?:(\d+) (style|shot) (\S+)|done)' 180 'hudshots.gsc''s next step'
        if (-not $m[1]) { break }
        $n, $kind, $name = $m[1], $m[2], $m[3]
        if ($kind -eq 'shot') { Save-Shot $name }
        Send-Cmd @("set hudshots_go $n")
    }
}

function Invoke-Main {
    Compile-Script
    if ($Attach) {
        Reset-LogReader
        Run-Steps $Styles[0]
        return
    }
    # (the client's own config only when its quickstart boots another map: -quickstart turns it on)
    $quick = (Get-Content -LiteralPath $Config -Raw | ConvertFrom-Json).quickstart
    if (-not $quick -or $quick.map -ne $Map -or ($quick.gametype -and $quick.gametype -ne 'zclassic')) {
        Backup-File $Config
        Set-JsonKeys $Config @{ map = $Map; gametype = 'zclassic' } 'quickstart'
    }
    Backup-File $EnhJson
    if (-not $KeepOverlays) { Set-JsonKeys $EnhJson @{ lui_debug = $false; Counter_Enabled = $false } $null }
    Set-JsonKeys $EnhJson @{ AltHud_Size = 100 } $null
    for ($i = 0; $i -lt $Styles.Count; $i++) {
        $style = $Styles[$i]
        $info = $StyleInfo[$style]
        $keys = @{ AltHud = [bool] $info.AltHud }
        if ($null -ne $info.Style) { $keys.AltHud_Style = $info.Style }
        Set-JsonKeys $EnhJson $keys $null
        Start-Match $style
        Run-Steps $style
        Stop-Match ($i -eq $Styles.Count - 1)
    }
}

#------------------------

try {
    Invoke-Main
    Write-Host "done: $Out" -ForegroundColor Green
} finally {
    if (Test-Path "$CmdFile.tmp") { Remove-Item -LiteralPath "$CmdFile.tmp" -ErrorAction SilentlyContinue }
    # (a run that failed: its game closed before the configs go back)
    if ($script:GameProc -and -not $LeaveRunning) { Stop-Match $false }
    Restore-Files
}
