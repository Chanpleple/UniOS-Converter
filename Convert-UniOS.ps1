#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
param(
    [switch]$CleanTemp,
    [switch]$DeepClean,
    [switch]$VirusScan,
    [switch]$RemoveExtras,
    [switch]$Privacy,
    [switch]$LinuxTools,
    [switch]$Fastfetch,
    [switch]$Apply,
    [ValidateRange(7, 365)]
    [int]$MinimumAgeDays = 14
)

if ($env:OS -ne 'Windows_NT') { throw 'This setup runs on Windows.' }
if (-not ($CleanTemp -or $DeepClean -or $VirusScan -or $RemoveExtras -or $Privacy -or $LinuxTools -or $Fastfetch)) {
    Write-Host 'Select a setup action. Example: .\Convert-UniOS.ps1 -CleanTemp -Privacy'
    return
}

$failures = New-Object 'System.Collections.Generic.List[string]'

function Test-SetupAction {
    param([string]$Target, [string]$Action)
    if (-not $Apply) {
        Write-Host ("Preview: {0} [{1}]" -f $Action, $Target)
        return $false
    }
    return $PSCmdlet.ShouldProcess($Target, $Action)
}

if ($CleanTemp) {
    # Use the standard per-user directory. Skip junctions and symbolic links.
    try {
        $tempPath = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Temp'
        $temp = Get-Item -LiteralPath $tempPath -ErrorAction Stop
        if (-not $temp.PSIsContainer -or ($temp.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'The per-user Temp directory is redirected or invalid.'
        }
        $cutoff = [DateTime]::UtcNow.AddDays(-$MinimumAgeDays)
        $files = @(Get-ChildItem -LiteralPath $temp.FullName -File -Force -ErrorAction Stop |
            Where-Object { $_.LastWriteTimeUtc -lt $cutoff -and
                -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) })
        $bytes = ($files | Measure-Object Length -Sum).Sum
        $target = '{0} direct files, {1:N1} MiB eligible' -f $files.Count, ($bytes / 1MB)
        if ($files.Count -and (Test-SetupAction $target 'Clear old user temp files')) {
            $removed = 0
            foreach ($file in $files) {
                try {
                    $current = Get-Item -LiteralPath $file.FullName -Force -ErrorAction Stop
                    if ($current.PSIsContainer -or $current.LastWriteTimeUtc -ge $cutoff -or
                        ($current.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
                    Remove-Item -LiteralPath $current.FullName -Force -Confirm:$false -ErrorAction Stop
                    $removed++
                } catch {
                    Write-Verbose "Could not delete $($file.Name)."
                }
            }
            Write-Host "Removed $removed of $($files.Count) eligible files. Locked or changed files were skipped."
        } else {
            Write-Host $target
        }
        Write-Host 'For Windows Update cleanup and other categories, use Settings > System > Storage > Cleanup recommendations.'
    } catch { $failures.Add("Temp cleanup: $($_.Exception.Message)") }
}

if ($RemoveExtras) {
    $optionalApps = @(
        'Clipchamp.Clipchamp',
        'Microsoft.BingNews',
        'Microsoft.BingWeather',
        'Microsoft.MicrosoftSolitaireCollection',
        'Microsoft.WindowsFeedbackHub',
        'Microsoft.WindowsMaps'
    )
    foreach ($name in $optionalApps) {
        try {
            $packages = @(Get-AppxPackage -Name $name -ErrorAction Stop |
                Where-Object { $_.Name -eq $name -and -not $_.NonRemovable -and -not $_.IsFramework })
            foreach ($package in $packages) {
                if (Test-SetupAction $package.Name 'Uninstall optional app for the current user') {
                    Remove-AppxPackage -Package $package.PackageFullName -Confirm:$false -ErrorAction Stop
                    Write-Host "Removed $($package.Name)."
                }
            }
        } catch { $failures.Add("App $name : $($_.Exception.Message)") }
    }
}

if ($Privacy) {
    $preferences = @(
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo'; Name = 'Enabled'; Label = 'Advertising ID' },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy'; Name = 'TailoredExperiencesWithDiagnosticDataEnabled'; Label = 'Tailored experiences' }
    )
    foreach ($setting in $preferences) {
        try {
            if (Test-SetupAction $setting.Label 'Turn off in current user settings') {
                if (-not (Test-Path -LiteralPath $setting.Path)) {
                    [void](New-Item -Path $setting.Path -Force -ErrorAction Stop)
                }
                [void](New-ItemProperty -LiteralPath $setting.Path -Name $setting.Name -Value 0 -PropertyType DWord -Force -ErrorAction Stop)
            }
        } catch { $failures.Add("Privacy setting $($setting.Label): $($_.Exception.Message)") }
    }
}

$packagesToInstall = @()
if ($LinuxTools) { $packagesToInstall += 'MSYS2.MSYS2' }
if ($Fastfetch) { $packagesToInstall += 'Fastfetch-cli.Fastfetch' }
foreach ($id in $packagesToInstall) {
    try {
        if (Test-SetupAction $id 'Install using WinGet') {
            $winget = Get-Command winget.exe -CommandType Application -ErrorAction Stop
            & $winget.Source install --id $id --exact --source winget --no-upgrade
            if ($LASTEXITCODE -ne 0) { throw "WinGet exited with code $LASTEXITCODE." }
        }
    } catch { $failures.Add("Install $id : $($_.Exception.Message)") }
}

if ($DeepClean -and (Test-SetupAction $env:SystemDrive 'Open Windows Disk Cleanup for category selection')) {
    try {
        Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\cleanmgr.exe') -ArgumentList "/d $($env:SystemDrive.TrimEnd(':'))" -Verb RunAs -ErrorAction Stop
    } catch { $failures.Add("Disk Cleanup: $($_.Exception.Message)") }
}

if ($VirusScan -and (Test-SetupAction 'Microsoft Defender' 'Update definitions and start a full scan')) {
    try {
        $scanScript = Join-Path $PSScriptRoot 'Scan-UniOS.ps1'
        $scanArgs = '-NoProfile -NoExit -File "{0}"' -f $scanScript
        Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList $scanArgs -Verb RunAs -ErrorAction Stop
        Write-Host 'The scan runs in a separate window. Check Windows Security for results.'
    } catch { $failures.Add("Defender scan: $($_.Exception.Message)") }
}

if ($failures.Count) { throw ($failures -join [Environment]::NewLine) }
if (-not $Apply) { Write-Host 'Preview complete. Add -Apply to execute the selected actions.' }
