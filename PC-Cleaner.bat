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
$free = { [math]::Round((Get-PSDrive C).Free / 1GB, 2) }
$before = & $free
Write-Host "Free space on C: right now: $before GB" -ForegroundColor Cyan
Write-Host "Step 1 of 2: deleting temporary files..." -ForegroundColor Cyan
foreach ($t in @($env:TEMP, "$env:WINDIR\Temp", "$env:LOCALAPPDATA\CrashDumps", "$env:LOCALAPPDATA\D3DSCache")) {
  if (Test-Path $t) { Get-ChildItem -LiteralPath $t -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }
}
Write-Host "Step 2 of 2: looking for leftovers of uninstalled apps (takes a minute)..." -ForegroundColor Cyan
$keys = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
$installedText = ((Get-ItemProperty $keys -ErrorAction SilentlyContinue | ForEach-Object { "$($_.DisplayName) $($_.Publisher) $($_.InstallLocation)" }) -join ' | ').ToLower()
$keep = 'microsoft','windows','packages','temp','programs','common files','windowsapps','package cache','nvidia','nvidia corporation','intel','amd','realtek','google','mozilla','python','pip','npm','npm-cache','node','git','jetbrains','godot','connecteddevicesplatform','comms','publishers','virtualstore','d3dscache','crashdumps','history','placeholdertilelogofolder','squirreltemp','gtk-3.0','microsoft help','dotnet','reference assemblies','windows defender','windows nt','windowspowershell','internet explorer','msbuild','uninstall information'
$roots = "$env:LOCALAPPDATA","$env:APPDATA","$env:ProgramData","$env:ProgramFiles","${env:ProgramFiles(x86)}"
$leftovers = foreach ($r in $roots) {
  if (-not (Test-Path $r)) { continue }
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
$after = & $free
Write-Host ""
Write-Host "Done! Free space now: $after GB (was $before GB)." -ForegroundColor Green
Write-Host "Picked folders are in the Recycle Bin. Empty it when you're sure everything still works." -ForegroundColor Cyan
