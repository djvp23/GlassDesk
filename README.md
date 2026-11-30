# Glass Desk for Windows

A source-only, macOS-inspired Windows desktop setup built on four existing Windhawk mods: a top menu bar and Dock, softer glass panels, translucent File Explorer styling, window animations, and positioned Windows flyouts.

**Repository owner and maintainer: [@djvp23](https://github.com/djvp23).** This repository assembles, customizes and documents the setup; the underlying Windhawk mods were created by their respective authors. Their original credits and licenses are retained in the source files and in [THIRD_PARTY.md](THIRD_PARTY.md).

## Before you start

- Windows 11 x64 and [Windhawk](https://windhawk.net/) with its development tools installed are required. Windows on ARM has not been tested. A Windows update, different monitor arrangement or other taskbar mod can change the result; this is not a promise of identical macOS behavior.
- Create a Windows restore point and note your existing Windhawk settings. These mods integrate with Explorer and other Windows processes.
- If a catalog version of any of the same mods is already enabled, **disable that original version before enabling the local modified version**. Running both can cause conflicts. Do not remove unrelated mods or settings.
- The source files keep their original mod IDs and author credits. Windhawk normally installs an editor-created copy with a `local@` prefix; a suffix may be added if an ID already exists. The exact ID shown by Windhawk is authoritative.
- This repository contains no precompiled DLLs, complete registry exports, personal app lists or machine-specific layouts. Each person compiles the code on their own machine and can select their own preferences.

## Install with Windhawk

1. Clone this private repository after its owner grants you access, or download a copy shared by the owner. Open the folder on the Windows computer.
2. In Windhawk, select **Create a new mod** and install its development tools if requested. Replace the editor's template with the complete contents of the first file listed below. Compile it, then leave editing mode.
3. Repeat for the remaining files. Enable only the local copies you want and keep conflicting catalog copies disabled.
4. Set your appearance preferences using Windhawk's mod settings and the Mac Island & Dock settings panel. [presets/appearance.json](presets/appearance.json) is a curated reference to the included look; it is not an automatic registry import. Explorer's two `controlStyles` entries are entered in its Windhawk settings.

| File | Upstream component | Purpose |
| --- | --- | --- |
| [mac-island-dock.wh.cpp](mods/mac-island-dock.wh.cpp) | Mac Island & Dock | Menu bar, Dock, glass and Control Center. |
| [windows-11-file-explorer-styler.wh.cpp](mods/windows-11-file-explorer-styler.wh.cpp) | Windows 11 File Explorer Styler | Explorer glass and the unselected-row hover adjustment. |
| [windows-animations.wh.cpp](mods/windows-animations.wh.cpp) | Windows Animations | Window animation customizations. |
| [shell-flyout-positions.wh.cpp](mods/shell-flyout-positions.wh.cpp) | Shell Flyout Positions | Start and Windows flyout placement. |

Windhawk's editor normally requires its development tools to compile source. See the [Windhawk editing guide](https://github.com/ramensoftware/windhawk/wiki/Editing-mode-guidelines) if you need help. You do not need Codex to use this package.

### PowerShell-assisted copying

From this folder in PowerShell, run one command at a time to copy a source file, then paste it into the Windhawk editor:

```powershell
.\scripts\copy-mod.ps1 -Mod dock
.\scripts\copy-mod.ps1 -Mod explorer
.\scripts\copy-mod.ps1 -Mod animations
.\scripts\copy-mod.ps1 -Mod flyouts
```

This helper only reads a packaged source file and replaces the clipboard; it does not install software or change Windows settings. Review scripts before running them. See [docs/preset.md](docs/preset.md) for the optional preset and rollback route.

## Restore your previous setup

Disable the local modified mods in Windhawk and re-enable any original mods you previously disabled. Restore any settings from your own backup or restore point. Windows Explorer may need to be reopened for some changes; the package does not restart it automatically.

The hover change covers the traced unselected ListView row state; other Explorer views may use different rendering. The window-group suggestion panel and monitor-edge snapping are separate behaviors, and the latter has not been confirmed at the bar's lower edge on every setup.

## Privacy and licensing

Read [SECURITY.md](SECURITY.md) before sharing changes. The preset excludes app IDs, monitor IDs, account identifiers and private settings. Some upstream features, including online lyrics, weather and calendars, may contact external services when enabled. In particular, lyrics lookup can send song details to LRCLIB.

The GPL-3.0 license is in [LICENSE](LICENSE); the separately MIT-licensed animation source and its attribution are described in [THIRD_PARTY.md](THIRD_PARTY.md). The supplied code is provided without a warranty; review the original source notices for each mod.
