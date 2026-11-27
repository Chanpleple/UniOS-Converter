#requires -Version 5.1
#requires -RunAsAdministrator

$ErrorActionPreference = 'Stop'
$status = Get-MpComputerStatus
if (-not $status.AntivirusEnabled -or $status.AMRunningMode -ne 'Normal') {
    throw 'Microsoft Defender is not the active antivirus. Run a full scan from your active antivirus app.'
}

try {
    Update-MpSignature -ErrorAction Stop
} catch {
    Write-Warning "Definitions update failed. Scanning with the installed definitions. $($_.Exception.Message)"
}

Write-Host 'Starting a full scan. This can take a long time.'
Start-MpScan -ScanType FullScan -ErrorAction Stop
Write-Host 'Open Windows Security > Virus & threat protection > Protection history to review detections.'
