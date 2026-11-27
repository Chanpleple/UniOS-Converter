# UniOS Converter

UniOS Converter adds a Linux-style toolchain and selectable cleanup and privacy options to Windows 11.

## Windows setup

Download the installer from a successful **Build UniOS Setup** run under **Actions**. Extract the artifact and open `UniOS-Setup.exe`. The installer is unsigned. Every system-change option starts unchecked. The setup installs its scripts under `%LOCALAPPDATA%\UniOS Converter`.

## Audit and preview

From the source or installed directory in Windows PowerShell 5.1:

```powershell
.\Install-UniOS.ps1
.\Convert-UniOS.ps1 -CleanTemp -RemoveExtras -Privacy -LinuxTools -Fastfetch
```

Add `-Apply` to apply the selected actions. The audit keeps data local. `-Json` prints the full inventory and `-Top 25` expands the size-ranked summary.

- **Temp cleanup** removes old files directly inside your user Temp folder. It skips subdirectories and links. Windows Storage settings cover other cleanup categories.
- **Optional apps** removes a fixed list of current-user packages, including Clipchamp, News, Weather, Solitaire, Feedback Hub, and Maps, when installed. It leaves app data cleanup and machine-wide provisioning to Windows.
- **Privacy** turns off the current user's advertising ID and tailored experiences. System diagnostic policies are managed separately.
- **Linux tools** installs MSYS2 via WinGet. Open MSYS2 to use Bash and GNU tools, and use its `pacman` to add packages. Debian binaries and APT require the planned Linux compatibility runtime.
- **Fastfetch** installs the Windows version via WinGet. Run `fastfetch --config .\unios-fastfetch.jsonc` in the installed directory to use the UniOS profile.

## Build the installer

From the repo root with NSIS installed, run `makensis Setup.nsi`.

Windows remains the base for games, drivers, and system updates.

## Deep cleanup, malware scan, and terminal

- **Deep cleanup** opens Windows Disk Cleanup for the system drive. Pick the categories in Windows before confirming deletion.
- **Malware scan** opens a separate administrator PowerShell window. It attempts to update Microsoft Defender definitions and starts a full scan. Check Windows Security's Protection history for detections.
- **UniOS Terminal** is a Start menu shortcut for a customized PowerShell session. It includes `unios-audit` and `unios-fetch` commands.

Preview cleanup and scanning with `./Convert-UniOS.ps1 -DeepClean -VirusScan`. Add `-Apply` to open the tools.

## Adding screenshots

Upload example PNG or JPG files to `docs/screenshots/`. Use cropped screenshots with personal information removed. Reference the uploaded files in this README:

```markdown
![UniOS setup wizard](docs/screenshots/setup.png)
```
