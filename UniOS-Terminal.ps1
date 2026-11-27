#requires -Version 5.1

$Host.UI.RawUI.WindowTitle = 'UniOS Terminal'
$global:UniOSRoot = $PSScriptRoot

function global:prompt {
    Write-Host 'UniOS ' -NoNewline -ForegroundColor Cyan
    return ('{0}> ' -f (Get-Location))
}

function global:unios-audit {
    & (Join-Path $global:UniOSRoot 'Install-UniOS.ps1') @args
}

function global:unios-fetch {
    $fastfetch = Get-Command fastfetch.exe -CommandType Application -ErrorAction Stop
    & $fastfetch.Source --config (Join-Path $global:UniOSRoot 'unios-fastfetch.jsonc') @args
}

Write-Host 'UniOS Terminal' -ForegroundColor Cyan
Write-Host 'unios-audit    Show disk space, apps, and startup entries'
Write-Host 'unios-fetch    Show the UniOS Fastfetch profile'
