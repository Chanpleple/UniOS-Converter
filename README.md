# UniOS Converter

UniOS Converter is a project to turn an existing Windows 11 installation into a leaner, customizable UniOS desktop while keeping Windows as the base for games and drivers.

## Run the audit

Open Windows PowerShell 5.1 in the repository folder and run:

```powershell
.\Install-UniOS.ps1
```

The audit reports fixed-drive space, desktop apps with installer-reported sizes, packaged apps for the current user, and common startup entries. It runs without administrator access, makes no changes to Windows, and sends no data over the network. Some installers omit app sizes, and the startup list covers entries reported by Windows rather than every background service.

Use `-Top 25` to show more desktop apps with size estimates. Use `-Json` to print the full inventory. Keep any real audit output local unless you choose to share it.

## What's next

- Preview selected cleanup actions before applying them.
- Add UniOS desktop branding, a centered launcher, and the UniOS Fastfetch profile.
- Build the Linux compatibility runtime and work toward real Debian APT support.
