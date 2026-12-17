<div align="center">

# PC Cleaner

**Free up space on Windows in one double-click.**

Clears out temp files, then finds the big folders that apps leave behind after you uninstall them. Anything it removes goes to the Recycle Bin, so you can always get it back.

[**⬇ Download PC-Cleaner.bat**](https://github.com/Senvor/PC-Cleaner/raw/main/PC-Cleaner.bat)

![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6?logo=windows&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)

</div>

---

## What is it?

PC Cleaner is a single `.bat` file. No installer, no account, nothing running in the background. It does two things:

- **Step 1, temp files:** empties the folders Windows and apps use as scratch space:
  - your user Temp folder (`%TEMP%`)
  - `C:\Windows\Temp`
  - crash dumps (`%LOCALAPPDATA%\CrashDumps`)
  - the DirectX shader cache (`%LOCALAPPDATA%\D3DSCache`)
- **Step 2, leftover app folders:** scans `AppData\Local`, `AppData\Roaming`, `ProgramData`, `Program Files` and `Program Files (x86)` for folders over **50 MB** that don't match anything still installed. It shows them in a list with their size and the date they were last used, and **you** pick which ones go.

At the end it tells you how much space you got back on `C:`.

## Why I Built It

My PC is old and kept running out of space. Most of it wasn't the apps I had. It was junk from apps I had uninstalled months ago, plus gigabytes of temp files. The usual "cleaner" apps are full of ads or want you to pay, so I wrote a small script that does the useful part and nothing else.

## How to Use It

1. [Download `PC-Cleaner.bat`](https://github.com/Senvor/PC-Cleaner/raw/main/PC-Cleaner.bat).
2. Double-click it. Windows asks for admin rights, so click **Yes**.
   - If you see **"Windows protected your PC"**, click **More info**, then **Run anyway**. This shows up for any downloaded script that isn't signed.
3. Step 1 runs on its own.
4. A window opens with a list of leftover folders. **Hold Ctrl and click** only the apps you *know* you uninstalled, then press **OK**. Not sure about one? Leave it.
5. Check that everything still works, then empty the Recycle Bin to actually free the space.

## Is It Safe?

- **Nothing in Step 2 is deleted without you picking it.** And picked folders go to the Recycle Bin, not straight into the void.
- Step 1 only touches temp and cache folders that Windows and apps rebuild on their own. Files that are in use get skipped.
- It never touches the registry, your Documents, Desktop, Downloads or any personal files.
- Common system and dev folders (Microsoft, Windows, NVIDIA, Intel, AMD, Google, Mozilla, Python, Node, npm, Git, JetBrains, Godot and more) are always skipped in Step 2.
- It's about 40 lines. Open it in Notepad and read the whole thing before you run it. You should do that with any script from the internet.

> [!WARNING]
> Step 1 deletes temp files permanently (they don't go to the Recycle Bin). That's normal for temp files, but close your open apps first in case one is using its temp folder for unsaved work.

## How It Works

The `.bat` is a small launcher: it asks for admin rights, then runs the PowerShell code stored in the same file.

1. Reads every installed app's name, publisher and install folder from the Windows uninstall list in the registry (read-only).
2. Lists the folders in the five locations above and drops any whose name matches an installed app or the skip list.
3. Measures what's left, keeps anything 50 MB or bigger, and shows it in `Out-GridView`.
4. Sends your picks to the Recycle Bin with `Microsoft.VisualBasic.FileIO.FileSystem.DeleteDirectory`.

## Requirements

- Windows 10 or 11
- Windows PowerShell 5.1 (it comes with Windows)
- Admin rights

## Built With

- Batch + Windows PowerShell
- `Microsoft.VisualBasic` (built into .NET) for Recycle Bin deletes

## License

[MIT](LICENSE). Use it, change it, share it.

<div align="center">
Made by <a href="https://github.com/Senvor">Senvor</a>
</div>
