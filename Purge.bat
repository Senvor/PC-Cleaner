@echo off
title Purge
set "PURGE_FILE=%~f0"
fltmc >nul 2>&1 && goto purge_run
if /i "%~1"=="/elevated" goto purge_noadmin
powershell -NoProfile -Command "try { Start-Process -FilePath $env:PURGE_FILE -ArgumentList '/elevated' -Verb RunAs -ErrorAction Stop } catch { exit 1 }" && exit /b
echo.
echo Purge needs admin rights, and Windows didn't get a Yes on the admin prompt.
echo Nothing was changed. Run Purge again and click Yes when Windows asks.
echo.
pause
exit /b 1
:purge_noadmin
echo.
echo Purge restarted itself to get admin rights, but it still doesn't have them.
echo Nothing was changed. Right-click Purge.bat and pick "Run as administrator".
echo.
pause
exit /b 1
:purge_run
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=Get-Content -LiteralPath $env:PURGE_FILE -Raw; $i=$s.IndexOf('#PS'+'START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PSSTART
Add-Type -AssemblyName Microsoft.VisualBasic
function Get-Files($dir, [datetime]$before = [datetime]::MaxValue) {
  # Lists files under a folder (last changed before $before) without following junctions or symlinks.
  $stack = New-Object System.Collections.Stack
  $stack.Push((New-Object System.IO.DirectoryInfo $dir))
  while ($stack.Count) {
    $d = $stack.Pop()
    try { $items = $d.GetFileSystemInfos() } catch { continue }
    foreach ($i in $items) {
      if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
      if ($i -is [IO.DirectoryInfo]) { $stack.Push($i) } elseif ($i.LastWriteTime -lt $before) { $i }
    }
  }
}
function Get-SizeMB($path, [datetime]$before = [datetime]::MaxValue) { try { [math]::Round(((Get-Files $path $before | Measure-Object Length -Sum).Sum) / 1MB, 1) } catch { 0 } }
function Send-ToBin($path, $ui = 'OnlyErrorDialogs') { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($path, $ui, 'SendToRecycleBin') }
function Get-FreeGB($drive) { try { [math]::Round((New-Object System.IO.DriveInfo $drive).AvailableFreeSpace / 1GB, 2) } catch { 0 } }
function Test-Link($path) { try { [bool]((Get-Item -LiteralPath $path -Force -ErrorAction Stop).Attributes -band [IO.FileAttributes]::ReparsePoint) } catch { $true } }
function Test-Yes($answer) { "$answer" -match '^\s*y' }
function Get-Norm($text) { "$text".ToLower() -replace '[\s_-]', '' }
function Clear-Folder($dir, [datetime]$before = [datetime]::MaxValue) {
  # Empties a folder without following junctions or symlinks (links are left alone).
  # With $before set, only files last changed before it go, plus old folders that end up empty.
  Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue | ForEach-Object {
    if ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) { return }
    if ($_.PSIsContainer) { $old = $_.LastWriteTime -lt $before; Clear-Folder $_.FullName $before; if ($old) { try { [IO.Directory]::Delete($_.FullName, $false) } catch { } } }
    elseif ($_.LastWriteTime -lt $before) { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue }
  }
}
function Test-Usb($drive) {
  # True for drives on a USB bus (external disks that Windows still calls "fixed").
  try { [bool]@(Get-Partition -DriveLetter $drive.Substring(0, 1) -ErrorAction Stop | Get-Disk -ErrorAction Stop | Where-Object { "$($_.BusType)" -eq 'USB' -or "$($_.BusType)" -eq '7' }).Count } catch { $false }
}
function Get-BinLimitMB($drive) {
  # The Recycle Bin size limit on a drive in MB, for the account running Purge. 0 means the bin is turned off; $null means unknown.
  try {
    $id = (Get-CimInstance Win32_Volume -Filter "DriveLetter='$drive'" -ErrorAction Stop).DeviceID
    if ("$id" -match '(\{[0-9A-Fa-f-]+\})') {
      $k = Get-ItemProperty -LiteralPath "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\BitBucket\Volume\$($Matches[1])" -ErrorAction Stop
      if ($k.NukeOnDelete -eq 1) { return 0 }
      if ($k.MaxCapacity -gt 0) { return [double]$k.MaxCapacity }
    }
  } catch { }
  return $null
}
# Every fixed local drive that is ready. CD/DVD, card readers, network, SUBST and USB drives are skipped.
$sys = $env:SystemDrive.ToUpper()
$substed = @(subst 2>$null | ForEach-Object { "$_".Substring(0, 2).ToUpper() })
$fixed = @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } | ForEach-Object { $_.Name.Substring(0, 2).ToUpper() } | Where-Object { $_ -ne $sys -and $substed -notcontains $_ } | Sort-Object -Unique)
$extra = @(); $usb = @()
foreach ($d in $fixed) { if (Test-Usb $d) { $usb += $d } else { $extra += $d } }
$drives = @($sys) + $extra
$before = @{}
foreach ($d in $drives) { $before[$d] = Get-FreeGB $d; Write-Host "Free space on $d right now: $($before[$d]) GB" -ForegroundColor Cyan }
if ($usb) { Write-Host "Leaving USB drive(s) $($usb -join ', ') alone." -ForegroundColor Cyan }
Write-Host "Step 1 of 3: deleting temporary files on $sys..." -ForegroundColor Cyan
foreach ($t in @($env:TEMP, "$env:WINDIR\Temp", "$env:LOCALAPPDATA\CrashDumps", "$env:LOCALAPPDATA\D3DSCache")) {
  if ($t -and (Test-Path -LiteralPath $t -PathType Container) -and -not (Test-Link $t)) { Clear-Folder $t }
}
Write-Host "Step 2 of 3: checking your other drives..." -ForegroundColor Cyan
$cutoff = (Get-Date).AddDays(-7)
$temps = @(); $tempMB = 0; $bins = @()
if (-not $extra) { Write-Host "No other drives found." -ForegroundColor Green }
$n = 0
foreach ($d in $extra) {
  $n++
  Write-Host "  Drive $d ($n of $($extra.Count))"
  foreach ($t in @("$d\Temp", "$d\tmp")) {
    if ((Test-Path -LiteralPath $t -PathType Container) -and -not (Test-Link $t)) {
      $mb = Get-SizeMB $t $cutoff
      if ($mb -gt 0) { Write-Host "    $t has $mb MB of files older than 7 days"; $temps += $t; $tempMB += $mb }
    }
  }
  $binMB = Get-SizeMB ($d + '\$Recycle.Bin')
  if ($binMB -gt 0) { Write-Host "    Recycle Bin on $d holds $binMB MB (all users)"; $bins += $d }
}
if ($temps) {
  $answer = Read-Host "Delete files older than 7 days in $($temps -join ', ') ($([math]::Round($tempMB, 1)) MB)? This can't be undone. Type Y for yes, or just press Enter to keep them"
  if (Test-Yes $answer) {
    foreach ($t in $temps) { Write-Host "  Clearing old files in $t"; Clear-Folder $t $cutoff }
  } else { Write-Host "  Kept the temp files." -ForegroundColor Green }
}
if ($bins) {
  $answer = Read-Host "Empty the Recycle Bin on $($bins -join ', ')? This can't be undone. Type Y for yes, or just press Enter to keep it"
  if (Test-Yes $answer) {
    foreach ($d in $bins) { Write-Host "  Emptying Recycle Bin on $d"; try { Clear-RecycleBin -DriveLetter $d.Substring(0, 1) -Force -ErrorAction Stop } catch { Write-Host "  Skipped (could not empty)" -ForegroundColor Yellow } }
  } else { Write-Host "  Kept the Recycle Bin." -ForegroundColor Green }
}
Write-Host "Step 3 of 3: looking for leftovers of uninstalled apps (takes a minute)..." -ForegroundColor Cyan
$keys = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
$installed = @(Get-ItemProperty $keys -ErrorAction SilentlyContinue | ForEach-Object { $_.DisplayName; $_.Publisher; $_.InstallLocation })
# Microsoft Store apps are not in the Uninstall keys, so add their names too.
try { $installed += @(Get-AppxPackage -AllUsers -ErrorAction Stop | ForEach-Object { $_.Name; $_.PackageFamilyName; $_.InstallLocation }) }
catch { try { $installed += @(Get-AppxPackage -ErrorAction Stop | ForEach-Object { $_.Name; $_.PackageFamilyName; $_.InstallLocation }) } catch { } }
# Names are compared without spaces, hyphens, underscores or case, so "Some-App" matches "Some App".
$installedText = Get-Norm (($installed | Where-Object { $_ }) -join '|')
$keep = @('microsoft','windows','packages','temp','programs','common files','windowsapps','package cache','nvidia','nvidia corporation','intel','amd','realtek','google','mozilla','python','pip','npm','npm-cache','node','git','jetbrains','godot','connecteddevicesplatform','comms','publishers','virtualstore','d3dscache','crashdumps','history','placeholdertilelogofolder','squirreltemp','gtk-3.0','microsoft help','dotnet','reference assemblies','windows defender','windows nt','windowspowershell','internet explorer','msbuild','uninstall information') | ForEach-Object { Get-Norm $_ }
$roots = @("$env:LOCALAPPDATA","$env:APPDATA","$env:ProgramData","$env:ProgramFiles","${env:ProgramFiles(x86)}")
$otherRoots = @(foreach ($d in $extra) { foreach ($r in @("$d\Program Files", "$d\Program Files (x86)", "$d\ProgramData")) { if (Test-Path -LiteralPath $r -PathType Container) { $r } } })
if ($otherRoots) {
  $answer = Read-Host "Also check $($otherRoots -join ', ')? Games and portable apps there often aren't on Windows' list of installed apps, so they can look uninstalled. Type Y for yes, or just press Enter to skip"
  if (Test-Yes $answer) { $roots += $otherRoots } else { Write-Host "  Skipped other drives." -ForegroundColor Green }
}
$leftovers = foreach ($r in $roots) {
  if (-not $r -or -not (Test-Path -LiteralPath $r -PathType Container)) { continue }
  Write-Host "  Checking $r"
  Get-ChildItem -LiteralPath $r -Directory -Force -ErrorAction SilentlyContinue | ForEach-Object {
    if ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) { return }
    $name = Get-Norm $_.Name
    if ($keep -contains $name -or $_.Name.StartsWith('.')) { return }
    if ($name.Length -ge 3 -and $installedText.Contains($name)) { return }
    $size = Get-SizeMB $_.FullName
    if ($size -ge 50) { [pscustomobject]@{ 'Size (MB)' = $size; Name = $_.Name; 'Last used' = $_.LastWriteTime.ToString('yyyy-MM-dd'); Path = $_.FullName } }
  }
}
$binned = @{}
if (-not $leftovers) { Write-Host "No big leftovers found." -ForegroundColor Green }
else {
  Write-Host "A window will open. Hold Ctrl and click the apps you KNOW you uninstalled, then press OK." -ForegroundColor Yellow
  $pick = $leftovers | Sort-Object 'Size (MB)' -Descending | Out-GridView -Title "Pick leftovers of apps you uninstalled (Ctrl+click), then OK. Unsure? Leave it." -PassThru
  foreach ($p in $pick) {
    $drv = $p.Path.Substring(0, 2).ToUpper()
    $limit = Get-BinLimitMB $drv
    if ($limit -eq 0 -or ($limit -and $p.'Size (MB)' -ge $limit)) {
      # Windows would delete this one for good instead of recycling it, so ask first.
      if ($limit -eq 0) { $why = "the Recycle Bin is turned off on $drv" } else { $why = "it's bigger than the Recycle Bin on $drv can hold ($limit MB)" }
      $answer = Read-Host "$($p.Name) ($($p.'Size (MB)') MB) can't go to the Recycle Bin because $why. Type Y to delete it for good, or just press Enter to keep it"
      if (-not (Test-Yes $answer)) { Write-Host "  Kept $($p.Name)." -ForegroundColor Green; continue }
      Write-Host "Deleting for good: $($p.Name)"
      try { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($p.Path, 'OnlyErrorDialogs', 'DeletePermanently') } catch { Write-Host "  Skipped (in use)" -ForegroundColor Yellow }
      continue
    }
    # If the limit is unknown, let Windows show its own dialogs, including "too big for the Recycle Bin".
    if ($null -eq $limit) { $ui = 'AllDialogs' } else { $ui = 'OnlyErrorDialogs' }
    Write-Host "Moving to Recycle Bin: $($p.Name)"
    try { Send-ToBin $p.Path $ui; $binned[$drv] += $p.'Size (MB)' }
    catch {
      $e = $_.Exception; if ($e.InnerException) { $e = $e.InnerException }
      if ($e -is [OperationCanceledException]) { Write-Host "  Kept (cancelled)" -ForegroundColor Green } else { Write-Host "  Skipped (in use)" -ForegroundColor Yellow }
    }
  }
}
Write-Host ""
$total = 0
foreach ($d in $drives) {
  $after = Get-FreeGB $d
  $freed = [math]::Round($after - $before[$d], 2)
  $total += $freed
  if ($freed -ge 0) { Write-Host "Free space on $d now: $after GB (was $($before[$d]) GB), freed $freed GB." -ForegroundColor Green }
  else { Write-Host "Free space on $d now: $after GB (was $($before[$d]) GB), $(-$freed) GB less. Other programs wrote to it while Purge ran." -ForegroundColor Yellow }
  if ($binned[$d]) { Write-Host "  About $([math]::Round($binned[$d] / 1024, 2)) GB more on $d once you empty the Recycle Bin." -ForegroundColor Cyan }
}
$total = [math]::Round($total, 2)
if ($total -ge 0) { Write-Host "Done! Freed $total GB in total across $($drives.Count) drive(s)." -ForegroundColor Green }
else { Write-Host "Done! Free space went down by $(-$total) GB across $($drives.Count) drive(s), because other programs wrote to disk while Purge ran." -ForegroundColor Yellow }
$binnedMB = 0; foreach ($v in $binned.Values) { $binnedMB += $v }
if ($binnedMB -gt 0) { Write-Host "Picked folders are in the Recycle Bin: about $([math]::Round($binnedMB / 1024, 2)) GB more once you empty it. Empty it when you're sure everything still works." -ForegroundColor Cyan }
