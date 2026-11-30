# Appearance preset

[appearance.json](../presets/appearance.json) records a deliberately small set of appearance preferences. It is not a registry export and contains no per-app visibility rules, paths, monitor identifiers, account identifiers, tray records or saved user data.

`windhawkSettings` refers to the mod settings shown in Windhawk. `inModPreferences` refers to settings chosen within Mac Island & Dock's own settings interface. The JSON field names are the mod's internal keys, not necessarily the labels displayed in its interface. Use the Windhawk interface or the optional script described below; do not import the JSON as a registry file.

The Explorer preset contains two custom styling entries. Preserve any existing user entries; the optional script refuses to overwrite occupied slots with different values. The setting names and supported theme can change in a later upstream version.

## Apply or restore the preset

First compile all four included mods in Windhawk. The script supports standard 64-bit Windows installations using Windhawk's HKLM configuration, and requires one unambiguous local copy of each included mod at the expected version. Disable enabled catalog copies of those mods first. Conflicting Explorer styling slots cause the script to stop without overwriting them.

From the repository folder, preview the proposed settings without changing them:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\apply-preset.ps1
```

After reviewing the output, open a 64-bit PowerShell window as administrator, return to the repository folder, and apply them:

```powershell
.\scripts\apply-preset.ps1 -Apply
```

The script prints the path to a backup under `%LOCALAPPDATA%\WindhawkGlassDesk\Backups`. Keep it private: it contains your previous settings. To restore those settings, use the exact printed path in an administrator PowerShell window:

```powershell
.\scripts\apply-preset.ps1 -Restore 'C:\path\to\your\printed-backup.json'
```

Restore stops if the relevant settings or mod identities have changed since applying the preset, so it does not overwrite later edits. Restart Windhawk if cached settings do not update; the script does not restart Explorer or enable mods.

The preset enables lyrics. When active, the upstream mod may send the current song's title and artist to LRCLIB to retrieve lyrics. Turn lyrics off if you do not want this behavior.

The preset includes a general bar order but no per-app rules, so app-specific ordering and visibility can differ from the original setup. Monitor geometry and Windows build differences can also change results. No desktop or snapping behavior is guaranteed to match another machine exactly.
