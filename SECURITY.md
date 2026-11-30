# Privacy and security

This repository is source-only. It deliberately excludes registry exports, backups, logs, screenshots, device identifiers, compiled DLLs, signed packages and user-specific configuration. The appearance preset is an explicit list of presentation values; it is not a full settings export.

Before committing, run `python scripts/check_privacy.py`. The check is also run in GitHub Actions. It scans both working and staged file contents and rejects unexpected files, common secret formats, profile paths, SIDs and private IP literals. Adding a legitimate new package file requires reviewing it and updating the explicit `ALLOWED` list in the checker. A scan cannot recognize every secret, and ignore rules do not protect tracked files or files added with force; review changes and Git history before sharing. CI runs after a push, so it cannot prevent the initial upload of a secret.

Windhawk mods run with broad access to Windows processes. Review the code and use a restore point before installing. This package does not automatically change registry values or download or run installers.

Some upstream features can access the network when enabled. For example, lyrics searches may send song information to LRCLIB; weather, calendars and external icon resources can contact their respective services. Review the mod settings and disable features you do not want. The repository being private or public does not by itself change the mod's runtime network behavior.

Do not post secrets, pairing codes, private registry exports or personal logs in issues. If a real credential has been exposed, revoke or rotate it; deleting a commit does not ensure all copies disappear.
