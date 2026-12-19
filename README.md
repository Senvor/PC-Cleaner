<div align="center">

# Purge

**Free up space on Windows in one double-click.**

Clears out temp files, then finds the big folders that apps leave behind after you uninstall them. It only deletes what you pick, and picked folders go to the Recycle Bin, so you can usually get them back.

**[Website](https://purge.senvor.dev)**

<img src="images/terminal.png" alt="Purge running in the terminal" width="800" />

</div>

---

## What is it?

Purge is a single `.bat` file for Windows 10 and 11. No installer, no account, nothing running in the background. It does two things:

- **Temp files**: empties your Temp folder, `C:\Windows\Temp`, crash dumps and the DirectX shader cache. On every other internal drive (`D:`, `E:`...) it asks before deleting files older than 7 days in `\Temp` and `\tmp`, and asks before emptying that drive's Recycle Bin.
- **Leftover app folders**: scans `AppData`, `ProgramData` and `Program Files` for folders over 50 MB that don't match anything still installed (including Microsoft Store apps), and lets **you** pick which ones go. `Program Files` and `ProgramData` on other drives are only checked if you say yes.

At the end it tells you how much space you got back on each drive, and in total, plus how much more you'll get once you empty the Recycle Bin.

## Why I Built It

My PC is old and kept running out of space. Most of it wasn't the apps I had. It was junk from apps I had uninstalled months ago, plus gigabytes of temp files. The usual cleaner apps are full of ads or want you to pay, so I wrote a small script that does the useful part and nothing else.

## How to Use It

1. Download [`Purge.bat`](https://github.com/Senvor/Purge/releases/latest/download/Purge.bat) from the [latest release](https://github.com/Senvor/Purge/releases/latest).
2. Double-click it and click **Yes** when Windows asks for admin rights. If you see "Windows protected your PC", click **More info**, then **Run anyway**.
3. Temp files on `C:` get cleared on their own. For other drives, Purge asks first before deleting old temp files or emptying the Recycle Bin: type **Y** for yes, or just press **Enter** to keep things as they are.
4. A window opens with a list of leftover folders. Hold **Ctrl** and click only the apps you *know* you uninstalled, then press **OK**. Not sure about one? Leave it.
5. Check that everything still works, then empty the Recycle Bin.

Purge only deletes what you pick: nothing in the leftover list is moved unless you pick it, and it never touches the registry.

## Good to know

- **The Recycle Bin has a size limit.** If a picked folder is bigger than the Recycle Bin on its drive can hold (or the bin is turned off), Windows would delete it for good. Purge checks this first and asks you before deleting it permanently. If it can't read the limit, Windows shows its own "too big for the Recycle Bin" prompt.
- **It cleans the account that clicks Yes.** If you're on a standard account and someone else types an admin password on the Windows prompt, Purge runs as that admin account. Your Temp and `AppData` folders are then *theirs*, not yours. The Recycle Bin size it shows for other drives counts every user's deleted files.
- **USB drives are left alone**, along with CD/DVD drives, card readers, network drives and `SUBST` drives.
- **Folders in `AppData` can hold app data** like settings or game saves. Pick only apps you know you uninstalled.

## Tech Stack

- **Batch** - asks for admin rights and launches the script
- **Windows PowerShell** - finds and cleans the folders
- **Microsoft.VisualBasic** - sends picked folders to the Recycle Bin

## Project Structure

```
Purge/
├── docs/              # website (purge.senvor.dev)
│   └── CNAME          # custom domain for GitHub Pages
├── images/            # README images
├── Purge.bat          # the cleaner (batch launcher + PowerShell)
└── LICENSE            # MIT License
```

## License

This project is licensed under the [MIT License](LICENSE). You're free to use, modify, and share it, as long as the original copyright notice is kept.
