#Requires -Version 5.1
# Registers POS Print Agent as a Windows service from the release ZIP (already
# compiled and self-contained: no .NET SDK needed). Run it from the extracted
# folder: right click > Run with PowerShell. It asks for administrator rights.
[CmdletBinding()]
param(
    [string]$InstallDir = "$env:ProgramFiles\POS Print Agent",
    [int]$Port = 18181
)

$principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList ("-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" " +
        "-InstallDir `"$InstallDir`" -Port $Port")
    exit 0
}

$ErrorActionPreference = 'Stop'
$source = Split-Path -Parent $PSCommandPath
$serviceName = 'PosPrintAgent'
if (-not (Test-Path (Join-Path $source 'PosPrintAgent.exe'))) {
    throw 'No se encontró PosPrintAgent.exe junto a este script. Descomprima el ZIP del release y ejecútelo desde esa carpeta.'
}

$old = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
if ($old) {
    Write-Host 'Deteniendo el servicio anterior...'
    Stop-Service $serviceName -Force -ErrorAction SilentlyContinue
    sc.exe delete $serviceName | Out-Null
    Start-Sleep -Seconds 2
}

# The token and the printer list live in the OS application-data folder, so
# replacing the program files keeps the configuration.
if ((Resolve-Path $source).Path.TrimEnd('\') -ne $InstallDir.TrimEnd('\')) {
    Write-Host "Copiando archivos a $InstallDir..."
    New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
    Get-ChildItem $source -Force | Where-Object { $_.Extension -ne '.ps1' } |
        Copy-Item -Destination $InstallDir -Recurse -Force
}
Get-ChildItem $InstallDir -Recurse -File | Unblock-File

$exe = Join-Path $InstallDir 'PosPrintAgent.exe'
New-Service -Name $serviceName -DisplayName 'POS Print Agent' -Description 'Agente local de impresión para Odoo POS' `
    -BinaryPathName "`"$exe`" --urls http://127.0.0.1:$Port" -StartupType Automatic | Out-Null
# Restart automatically if it stops unexpectedly.
sc.exe failure $serviceName reset= 86400 actions= restart/5000/restart/5000/restart/5000 | Out-Null
Start-Service $serviceName

$url = "http://127.0.0.1:$Port"
$ok = $false
foreach ($i in 1..10) {
    try { Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 3 | Out-Null; $ok = $true; break } catch { Start-Sleep -Seconds 1 }
}
Write-Host ''
if ($ok) { Write-Host 'Servicio instalado y respondiendo.' -ForegroundColor Green }
else { Write-Host "El servicio quedó instalado pero no responde en $url. Revise el Visor de eventos." -ForegroundColor Yellow }
Write-Host "Configuración web: $url"
Write-Host "Directorio: $InstallDir"
Start-Process $url
Read-Host 'Presione Enter para cerrar'
