<div align="center">

# Purge

**Free up space on Windows in one double-click.**

Clears out temp files on every drive, then finds the big folders that apps leave behind after you uninstall them. Anything it removes from those goes to the Recycle Bin, so you can always get it back.

**[Website](https://purge.senvor.dev)**

<img src="images/terminal.png" alt="Purge running in the terminal" width="800" />

</div>

---

## What is it?

Purge is a single `.bat` file for Windows 10 and 11. No installer, no account, nothing running in the background. It does two things:

- **Temp files**: empties your Temp folder, `C:\Windows\Temp`, crash dumps and the DirectX shader cache. On every other drive (`D:`, `E:`...) it empties `\Temp` and `\tmp` and offers to empty that drive's Recycle Bin.
- **Leftover app folders**: scans `AppData`, `ProgramData` and `Program Files` on every drive for folders over 50 MB that don't match anything still installed, and lets **you** pick which ones go.

At the end it tells you how much space you got back on each drive, and in total.

## Why I Built It

My PC is old and kept running out of space. Most of it wasn't the apps I had. It was junk from apps I had uninstalled months ago, plus gigabytes of temp files. The usual cleaner apps are full of ads or want you to pay, so I wrote a small script that does the useful part and nothing else.

## How to Use It

1. Download [`Purge.bat`](https://github.com/Senvor/Purge/raw/main/Purge.bat).
2. Double-click it and click **Yes** when Windows asks for admin rights. If you see "Windows protected your PC", click **More info**, then **Run anyway**.
3. Temp files get cleared on their own. If another drive's Recycle Bin has anything in it, Purge asks first: type **Y** to empty it, or just press **Enter** to keep it.
4. A window opens with a list of leftover folders. Hold **Ctrl** and click only the apps you *know* you uninstalled, then press **OK**. Not sure about one? Leave it.
5. Check that everything still works, then empty the Recycle Bin.

Nothing in the leftover list is deleted unless you pick it, and it never touches your personal files or the registry.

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
