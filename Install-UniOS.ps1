#requires -Version 5.1
<#
.SYNOPSIS
    Runs the read-only UniOS setup audit.
.DESCRIPTION
    Reports fixed-drive space, installed desktop and packaged apps, and common
    Windows startup entries. Runs as the current user with no elevation.
.PARAMETER Top
    Number of desktop apps with reported sizes to show in the console summary.
.PARAMETER Json
    Print the full inventory as JSON instead of the console summary.
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 500)]
    [int]$Top = 15,

    [switch]$Json
)

if ($env:OS -ne 'Windows_NT') {
    throw 'Run this audit in PowerShell on your Windows PC.'
}

$auditWarnings = New-Object 'System.Collections.Generic.List[string]'

$drives = @()
try {
    $drives = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 3' -ErrorAction Stop |
        Where-Object { $null -ne $_.FreeSpace -and $null -ne $_.Size } |
        Sort-Object DeviceID |
        ForEach-Object {
            [pscustomobject]@{
                Drive = $_.DeviceID
                Label = $_.VolumeName
                FreeGiB = [math]::Round($_.FreeSpace / 1GB, 2)
                UsedGiB = [math]::Round(($_.Size - $_.FreeSpace) / 1GB, 2)
                CapacityGiB = [math]::Round($_.Size / 1GB, 2)
            }
        })
} catch {
    $auditWarnings.Add('Could not read fixed-drive space.')
}

$uninstallRoots = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
)

$desktopApps = @(foreach ($root in $uninstallRoots) {
    try {
        if (-not (Test-Path -LiteralPath $root -ErrorAction Stop)) { continue }
        $keys = Get-ChildItem -LiteralPath $root -ErrorAction Stop
    } catch {
        $auditWarnings.Add("Could not inspect desktop app inventory under $root.")
        continue
    }

    foreach ($key in $keys) {
        try {
            $entry = Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction Stop
        } catch {
            $auditWarnings.Add('A desktop app inventory entry could not be read.')
            continue
        }
        if (-not $entry.DisplayName -or $entry.SystemComponent -eq 1 -or $entry.ParentKeyName) { continue }

        $estimatedKiB = 0L
        $reportedMiB = $null
        if ([long]::TryParse([string]$entry.EstimatedSize, [ref]$estimatedKiB) -and $estimatedKiB -gt 0) {
            $reportedMiB = [math]::Round($estimatedKiB / 1KB, 2)
        }

        [pscustomobject]@{
            Name = $entry.DisplayName
            Version = $entry.DisplayVersion
            Publisher = $entry.Publisher
            Scope = if ($root.StartsWith('HKCU:')) { 'Current user' } else { 'Machine' }
            ReportedMiB = $reportedMiB
        }
    }
})
$desktopApps = @($desktopApps | Sort-Object -Property Name, Version, Publisher, Scope, ReportedMiB -Unique)

$packagedApps = @()
try {
    $packagedApps = @(Get-AppxPackage -ErrorAction Stop |
        Where-Object { -not $_.IsFramework -and -not $_.IsResourcePackage } |
        Sort-Object Name |
        ForEach-Object {
            [pscustomobject]@{
                Name = $_.Name
                Version = [string]$_.Version
                NonRemovable = [bool]$_.NonRemovable
            }
        })
} catch {
    $auditWarnings.Add('Could not read packaged apps. Try running from Windows PowerShell 5.1.')
}

$startup = @()
try {
    $startup = @(Get-CimInstance -ClassName Win32_StartupCommand -ErrorAction Stop |
        Sort-Object Name, Location |
        Select-Object Name, Location)
} catch {
    $auditWarnings.Add('Could not read startup entries.')
}

$report = [pscustomobject]@{
    AuditVersion = '0.1.0'
    CollectedAt = (Get-Date).ToString('o')
    FixedDrives = $drives
    DesktopApps = $desktopApps
    CurrentUserPackagedApps = $packagedApps
    StartupEntries = $startup
    Warnings = @($auditWarnings.ToArray())
}

if ($Json) {
    $report | ConvertTo-Json -Depth 5
    return
}

Write-Host 'UniOS setup audit 0.1.0'
Write-Host "`nFixed drive space"
if ($drives.Count) { $drives | Format-Table -AutoSize | Out-Host } else { Write-Host 'No drive data returned.' }

$largestApps = @($desktopApps | Where-Object { $null -ne $_.ReportedMiB } |
    Sort-Object -Property @{ Expression = 'ReportedMiB'; Descending = $true }, Name |
    Select-Object -First $Top)
Write-Host "`nLargest desktop apps with a size reported by their installer"
if ($largestApps.Count) {
    $largestApps | Format-Table Name, ReportedMiB, Publisher, Scope -AutoSize | Out-Host
} else {
    Write-Host 'No desktop app sizes were reported.'
}
$missingSize = @($desktopApps | Where-Object { $null -eq $_.ReportedMiB }).Count
Write-Host ("Desktop apps: {0} ({1} without a reported size)" -f $desktopApps.Count, $missingSize)

Write-Host "`nPackaged apps for the current user"
if ($packagedApps.Count) {
    $packagedApps | Format-Table Name, Version, NonRemovable -AutoSize | Out-Host
} else {
    Write-Host 'No packaged app data returned.'
}

Write-Host "`nStartup entries reported by Windows"
if ($startup.Count) { $startup | Format-Table -AutoSize | Out-Host } else { Write-Host 'No startup entries returned.' }
foreach ($message in $auditWarnings) { Write-Warning $message }
Write-Host 'Use -Json to view the complete desktop app inventory.'
