#Requires -Version 5.1
<#
.SYNOPSIS
  Desinstala Pos Bridge: elimina la tarea programada y la carpeta de instalacion.
#>

param(
  [string]$InstallDir = "$env:ProgramFiles\PosBridge",
  [string]$TaskName = "PosBridge"
)

$ErrorActionPreference = "Stop"

function Test-IsAdmin {
  $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
  $principal = New-Object Security.Principal.WindowsPrincipal($identity)
  return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-IsAdmin)) {
  throw "La desinstalacion debe ejecutarse como Administrador. Usa uninstall.bat."
}

Write-Host ""
Write-Host "Desinstalando Pos Bridge..." -ForegroundColor Cyan

$task = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
if ($task) {
  Stop-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
  Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
  Write-Host "Tarea programada '$TaskName' eliminada." -ForegroundColor Green
}
else {
  Write-Host "No se encontro la tarea '$TaskName'." -ForegroundColor DarkGray
}

Get-NetTCPConnection -LocalPort 17890 -ErrorAction SilentlyContinue |
  ForEach-Object {
    Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue
  }

if (Test-Path $InstallDir) {
  Remove-Item -LiteralPath $InstallDir -Recurse -Force
  Write-Host "Carpeta eliminada: $InstallDir" -ForegroundColor Green
}
else {
  Write-Host "No se encontro la carpeta: $InstallDir" -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "Pos Bridge desinstalado." -ForegroundColor Green
