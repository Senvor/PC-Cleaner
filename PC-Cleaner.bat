@echo off
title PC Cleaner
net session >nul 2>&1 || (powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs" & exit /b)
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=Get-Content -LiteralPath '%~f0' -Raw; $i=$s.IndexOf('#PS'+'START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PSSTART
Add-Type -AssemblyName Microsoft.VisualBasic
function Get-SizeMB($path) { try { [math]::Round(((Get-ChildItem -LiteralPath $path -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum) / 1MB, 1) } catch { 0 } }
function Send-ToBin($path) { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($path, 'OnlyErrorDialogs', 'SendToRecycleBin') }
function Get-FreeGB($drive) { try { [math]::Round((New-Object System.IO.DriveInfo $drive).AvailableFreeSpace / 1GB, 2) } catch { 0 } }
function Test-Link($path) { try { [bool]((Get-Item -LiteralPath $path -Force -ErrorAction Stop).Attributes -band [IO.FileAttributes]::ReparsePoint) } catch { $true } }
function Clear-Folder($dir) {
  # Empties a folder without following junctions or symlinks (links are left alone).
  Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue | ForEach-Object {
    if ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) { return }
    if ($_.PSIsContainer) { Clear-Folder $_.FullName; try { [IO.Directory]::Delete($_.FullName, $false) } catch { } }
    else { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue }
  }
}
# Every fixed local drive that is ready. CD/DVD, card readers, network and SUBST drives are skipped.
$sys = $env:SystemDrive.ToUpper()
$substed = @(subst 2>$null | ForEach-Object { "$_".Substring(0, 2).ToUpper() })
$extra = @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } | ForEach-Object { $_.Name.Substring(0, 2).ToUpper() } | Where-Object { $_ -ne $sys -and $substed -notcontains $_ } | Sort-Object -Unique)
$drives = @($sys) + $extra
$before = @{}
foreach ($d in $drives) { $before[$d] = Get-FreeGB $d; Write-Host "Free space on $d right now: $($before[$d]) GB" -ForegroundColor Cyan }
Write-Host "Step 1 of 3: deleting temporary files on $sys..." -ForegroundColor Cyan
foreach ($t in @($env:TEMP, "$env:WINDIR\Temp", "$env:LOCALAPPDATA\CrashDumps", "$env:LOCALAPPDATA\D3DSCache")) {
  if (Test-Path $t) { Get-ChildItem -LiteralPath $t -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }
}
Write-Host "Step 2 of 3: cleaning your other drives..." -ForegroundColor Cyan
$bins = @()
if (-not $extra) { Write-Host "No other drives found." -ForegroundColor Green }
$n = 0
foreach ($d in $extra) {
  $n++
  Write-Host "  Drive $d ($n of $($extra.Count))"
  foreach ($t in @("$d\Temp", "$d\tmp")) {
    if ((Test-Path -LiteralPath $t -PathType Container) -and -not (Test-Link $t)) { Write-Host "    Clearing $t"; Clear-Folder $t }
  }
  $binMB = Get-SizeMB ($d + '\$Recycle.Bin')
  if ($binMB -gt 0) { Write-Host "    Recycle Bin on $d holds $binMB MB"; $bins += $d }
}
if ($bins) {
  $answer = Read-Host "Empty the Recycle Bin on $($bins -join ', ')? This can't be undone. Type Y for yes, or just press Enter to keep it"
  if ($answer -match '^\s*y') {
    foreach ($d in $bins) { Write-Host "  Emptying Recycle Bin on $d"; try { Clear-RecycleBin -DriveLetter $d.Substring(0, 1) -Force -ErrorAction Stop } catch { Write-Host "  Skipped (could not empty)" -ForegroundColor Yellow } }
  } else { Write-Host "  Kept the Recycle Bin." -ForegroundColor Green }
}
Write-Host "Step 3 of 3: looking for leftovers of uninstalled apps (takes a minute)..." -ForegroundColor Cyan
$keys = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
$installedText = ((Get-ItemProperty $keys -ErrorAction SilentlyContinue | ForEach-Object { "$($_.DisplayName) $($_.Publisher) $($_.InstallLocation)" }) -join ' | ').ToLower()
$keep = 'microsoft','windows','packages','temp','programs','common files','windowsapps','package cache','nvidia','nvidia corporation','intel','amd','realtek','google','mozilla','python','pip','npm','npm-cache','node','git','jetbrains','godot','connecteddevicesplatform','comms','publishers','virtualstore','d3dscache','crashdumps','history','placeholdertilelogofolder','squirreltemp','gtk-3.0','microsoft help','dotnet','reference assemblies','windows defender','windows nt','windowspowershell','internet explorer','msbuild','uninstall information'
$roots = @("$env:LOCALAPPDATA","$env:APPDATA","$env:ProgramData","$env:ProgramFiles","${env:ProgramFiles(x86)}")
foreach ($d in $extra) { $roots += "$d\Program Files", "$d\Program Files (x86)", "$d\ProgramData" }
$leftovers = foreach ($r in $roots) {
  if (-not $r -or -not (Test-Path -LiteralPath $r -PathType Container)) { continue }
  Write-Host "  Checking $r"
  Get-ChildItem -LiteralPath $r -Directory -Force -ErrorAction SilentlyContinue | ForEach-Object {
    $name = $_.Name.ToLower()
    if ($keep -contains $name -or $name.StartsWith('.')) { return }
    if ($name.Length -ge 3 -and $installedText.Contains($name)) { return }
    $size = Get-SizeMB $_.FullName
    if ($size -ge 50) { [pscustomobject]@{ 'Size (MB)' = $size; Name = $_.Name; 'Last used' = $_.LastWriteTime.ToString('yyyy-MM-dd'); Path = $_.FullName } }
  }
}
if (-not $leftovers) { Write-Host "No big leftovers found." -ForegroundColor Green }
else {
  Write-Host "A window will open. Hold Ctrl and click the apps you KNOW you uninstalled, then press OK." -ForegroundColor Yellow
  $pick = $leftovers | Sort-Object 'Size (MB)' -Descending | Out-GridView -Title "Pick leftovers of apps you uninstalled (Ctrl+click), then OK. Unsure? Leave it." -PassThru
  foreach ($p in $pick) { Write-Host "Moving to Recycle Bin: $($p.Name)"; try { Send-ToBin $p.Path } catch { Write-Host "  Skipped (in use)" -ForegroundColor Yellow } }
}
Write-Host ""
$total = 0
foreach ($d in $drives) {
  $after = Get-FreeGB $d
  $freed = [math]::Round([math]::Max(0.0, $after - $before[$d]), 2)
  $total += $freed
  Write-Host "Free space on $d now: $after GB (was $($before[$d]) GB), freed $freed GB." -ForegroundColor Green
}
Write-Host "Done! Freed $([math]::Round($total, 2)) GB in total across $($drives.Count) drive(s)." -ForegroundColor Green
Write-Host "Picked folders are in the Recycle Bin. Empty it when you're sure everything still works." -ForegroundColor Cyan
