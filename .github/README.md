# ScreenCycle

Turns a Windows 11 PC into a display screen. Websites, apps, documents and open windows take turns
full screen, each for the time you choose. It runs quietly in the system tray.

## Start it

Download the repository (green **Code** button, then **Download ZIP**), unzip it anywhere and double-click
**`ScreenCycle.cmd`**. The first time, a welcome window lets you:

- install it on this PC (default `%LocalAppData%\Programs\ScreenCycle`, you can pick another folder), or run it from the folder you unzipped,
- add a desktop and a Start menu shortcut,
- start it with Windows.

Then add your screens and click **Start rotation**. Changes are saved as you go.

ScreenCycle runs through the PowerShell built into Windows (`app\ScreenCycle.ps1` holds the whole program), so it
works even on PCs where Smart App Control blocks unsigned `.exe` files.

## What a screen can be

- **Website**: opens in its own private browser window with no tabs or address bar. Edge, Chrome, Firefox and
  Brave are found automatically, and sign ins made there are kept. Pick **My profile** to use your own browser
  profile instead, so you are already signed in.
- **App or file**: any `.exe`, shortcut (`.lnk`), PDF, picture or slide deck (argument `/S` starts a PowerPoint slideshow).
- **Open window**: matched by part of its title or its process name. **Pick an open window** fills both for you.

Each screen has its own time, display mode (full screen, maximized or as it is), an optional refresh (F5)
each time it comes up, and for apps that draw their own title bar, a way to hide it.

## Using it

Left-click the tray icon to open ScreenCycle. Right-click it for pause, next, previous, show now and quit.
The rotation pauses while the window is open and starts again when you close it.

| Default shortcut | Action |
|---|---|
| `Ctrl + Alt + P` | Pause or resume |
| `Ctrl + Alt + Right` / `Left` | Next or previous screen |
| `Ctrl + Alt + S` | Open ScreenCycle |
| `Ctrl + Alt + Q` | Quit |

Shortcuts can be changed in the **Shortcuts** tab. They work everywhere, even over full screen apps.

## Behavior options

- Crossfade or fade through black between screens, with a short loading screen at start.
- Pause when someone uses the mouse or keyboard, then resume after a delay.
- Reopen screens that were closed, keep the display awake, hide the taskbar while rotating.
- Thin progress line, short on-screen messages, move the pointer out of the way.
- Close the apps ScreenCycle opened when you quit.

## Settings

The **Settings** tab has English or Français, Light, System or Dark theme, start with Windows, the desktop and
Start menu shortcuts, settings export and import, the logs folder, and Install or Uninstall.

## Files

- Settings: `data\settings.json` next to `ScreenCycle.cmd`. Settings from older versions are moved in automatically.
- Logs: `logs\`, one file per day, kept 14 days.
- Browser profiles for websites: `%LocalAppData%\ScreenCycle\profiles\`

## Command line

```
powershell -ExecutionPolicy Bypass -File app\ScreenCycle.ps1 [--settings] [--no-start] [--exit] [--uninstall]
```

`--exit` cleanly stops a running ScreenCycle, which is handy for maintenance scripts.

## Build

```
powershell -ExecutionPolicy Bypass -File app\build.ps1
```

This uses the C# compiler built into Windows (.NET Framework 4.8), so no SDK is needed. Sources are in `app\src\`.

## Known limits

- A few apps refuse to grow over the taskbar (for example the new Windows 11 Notepad). Turn on **Hide the taskbar** for those.
- Apps that draw their own title bar without telling Windows its size: set **App title bar** to **Cut the top**.

## License

MIT, see [LICENSE](LICENSE). Made by NovaFox.
