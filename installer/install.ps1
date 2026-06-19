#Requires -Version 5.1
<#
.SYNOPSIS
  Instala Pos Bridge en Windows, compila el servicio y crea una tarea programada al iniciar sesion.

.NOTES
  Ejecutar como Administrador (install.bat lo eleva automaticamente).
#>

param(
  [string]$InstallDir = "$env:ProgramFiles\PosBridge",
  [string]$TaskName = "PosBridge",
  [switch]$SkipNodeInstall,
  [switch]$SkipCopy
)

$ErrorActionPreference = "Stop"

function Write-Step {
  param([string]$Message)
  Write-Host ""
  Write-Host "==> $Message" -ForegroundColor Cyan
}

function Test-IsAdmin {
  $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
  $principal = New-Object Security.Principal.WindowsPrincipal($identity)
  return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-NodeExecutable {
  $cmd = Get-Command node -ErrorAction SilentlyContinue
  if ($cmd -and (Test-Path $cmd.Source)) {
    return $cmd.Source
  }
  return $null
}

function Install-NodeJs {
  Write-Step "Node.js no encontrado. Intentando instalar con winget..."
  $winget = Get-Command winget -ErrorAction SilentlyContinue
  if (-not $winget) {
    throw "Node.js 18+ es obligatorio. Instalalo desde https://nodejs.org/ y volve a ejecutar el instalador."
  }

  & winget install --id OpenJS.NodeJS.LTS -e `
    --accept-package-agreements `
    --accept-source-agreements `
    --disable-interactivity | Out-Host

  $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" `
    + [System.Environment]::GetEnvironmentVariable("Path", "User")

  $node = Get-NodeExecutable
  if (-not $node) {
    throw "Node.js se instalo pero no esta en PATH. Reinicia la PC e intenta de nuevo."
  }
  return $node
}

function Copy-PosBridgeFiles {
  param(
    [string]$SourceRoot,
    [string]$TargetRoot
  )

  $items = @(
    "package.json",
    "package-lock.json",
    "tsconfig.json",
    "src",
    "scripts"
  )

  if (-not (Test-Path $TargetRoot)) {
    New-Item -ItemType Directory -Path $TargetRoot -Force | Out-Null
  }

  foreach ($item in $items) {
    $from = Join-Path $SourceRoot $item
    if (-not (Test-Path $from)) {
      throw "Falta el archivo o carpeta requerido: $from"
    }
    $to = Join-Path $TargetRoot $item
    if (Test-Path $to) {
      Remove-Item -LiteralPath $to -Recurse -Force
    }
    Copy-Item -LiteralPath $from -Destination $to -Recurse -Force
  }

  $vbsSource = Join-Path $PSScriptRoot "Start-PosBridge.vbs"
  $vbsTarget = Join-Path $TargetRoot "Start-PosBridge.vbs"
  Copy-Item -LiteralPath $vbsSource -Destination $vbsTarget -Force
}

function Install-NpmDependencies {
  param([string]$WorkDir)

  Push-Location $WorkDir
  try {
    Write-Step "Instalando dependencias npm..."
    & npm ci 2>&1 | Out-Host
    if ($LASTEXITCODE -ne 0) {
      throw "npm ci fallo con codigo $LASTEXITCODE"
    }

    Write-Step "Compilando Pos Bridge..."
    & npm run build 2>&1 | Out-Host
    if ($LASTEXITCODE -ne 0) {
      throw "npm run build fallo con codigo $LASTEXITCODE"
    }

    Write-Step "Eliminando dependencias de desarrollo..."
    & npm prune --omit=dev 2>&1 | Out-Host
    if ($LASTEXITCODE -ne 0) {
      throw "npm prune fallo con codigo $LASTEXITCODE"
    }
  }
  finally {
    Pop-Location
  }
}

function Get-InteractiveUser {
  $loggedIn = (Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue).UserName
  if ($loggedIn) {
    return $loggedIn
  }
  return "$env:USERDOMAIN\$env:USERNAME"
}

function Register-PosBridgeTask {
  param(
    [string]$TaskName,
    [string]$InstallDir,
    [string]$NodePath
  )

  Write-Step "Configurando tarea programada '$TaskName'..."

  $vbsPath = Join-Path $InstallDir "Start-PosBridge.vbs"
  $nodePathFile = Join-Path $InstallDir "node-path.txt"
  Set-Content -Path $nodePathFile -Value $NodePath -Encoding ASCII -NoNewline

  $existing = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
  if ($existing) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
  }

  $runAsUser = Get-InteractiveUser
  $runAsUserName = $runAsUser.Split('\')[-1]
  Write-Host "Usuario de la tarea: $runAsUser" -ForegroundColor DarkGray

  $argument = '"' + $vbsPath + '"'
  $action = New-ScheduledTaskAction `
    -Execute "wscript.exe" `
    -Argument $argument `
    -WorkingDirectory $InstallDir

  $trigger = New-ScheduledTaskTrigger -AtLogOn -User $runAsUserName

  $settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -RestartCount 3 `
    -RestartInterval (New-TimeSpan -Minutes 1) `
    -ExecutionTimeLimit (New-TimeSpan -Seconds 0)

  $principal = New-ScheduledTaskPrincipal `
    -UserId $runAsUser `
    -LogonType Interactive `
    -RunLevel Limited

  $description = "Pos Bridge - servicio local de impresion POS (http://127.0.0.1:17890)"

  Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $action `
    -Trigger $trigger `
    -Settings $settings `
    -Principal $principal `
    -Description $description | Out-Null

  Start-ScheduledTask -TaskName $TaskName
}

function Test-PosBridgeHealth {
  param([int]$Retries = 10)

  for ($i = 1; $i -le $Retries; $i++) {
    Start-Sleep -Seconds 1
    try {
      $resp = Invoke-RestMethod -Uri "http://127.0.0.1:17890/health" -TimeoutSec 3
      if ($resp.ok -eq $true) {
        return $true
      }
    }
    catch {
      # reintentar
    }
  }
  return $false
}

# --- Main ---

if (-not (Test-IsAdmin)) {
  throw "Este instalador debe ejecutarse como Administrador. Usa install.bat."
}

$SourceRoot = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $SourceRoot "package.json"))) {
  throw "No se encontro pos-bridge en $SourceRoot"
}

Write-Host ""
Write-Host "Instalador Pos Bridge v1.0" -ForegroundColor Green
Write-Host "============================" -ForegroundColor Green

Write-Step "Verificando Node.js..."
$nodePath = Get-NodeExecutable
if (-not $nodePath -and -not $SkipNodeInstall) {
  $nodePath = Install-NodeJs
}
elseif (-not $nodePath) {
  throw "Node.js no esta instalado. Instalalo manualmente o ejecuta sin -SkipNodeInstall."
}

$nodeVersion = & $nodePath -v
Write-Host "Node.js: $nodeVersion ($nodePath)" -ForegroundColor DarkGray

if (-not $SkipCopy) {
  Write-Step "Copiando archivos a $InstallDir..."
  Copy-PosBridgeFiles -SourceRoot $SourceRoot -TargetRoot $InstallDir
}
else {
  Write-Step "Omitiendo copia (archivos ya en $InstallDir)..."
  $vbsSource = Join-Path $PSScriptRoot "Start-PosBridge.vbs"
  $vbsTarget = Join-Path $InstallDir "Start-PosBridge.vbs"
  Copy-Item -LiteralPath $vbsSource -Destination $vbsTarget -Force
}

Install-NpmDependencies -WorkDir $InstallDir

Register-PosBridgeTask -TaskName $TaskName -InstallDir $InstallDir -NodePath $nodePath

Write-Step "Verificando servicio..."
if (Test-PosBridgeHealth) {
  Write-Host ""
  Write-Host "Pos Bridge respondio correctamente en http://127.0.0.1:17890/health" -ForegroundColor Green
}
else {
  Write-Host ""
  Write-Host "Instalacion completada, pero el servicio no respondio todavia." -ForegroundColor Yellow
  Write-Host "Revisa el Programador de tareas > PosBridge o ejecuta manualmente:" -ForegroundColor Yellow
  Write-Host "  wscript.exe `"$InstallDir\Start-PosBridge.vbs`"" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Instalacion completada" -ForegroundColor Green
Write-Host "  Carpeta: $InstallDir"
Write-Host "  Tarea:   $TaskName (al iniciar sesion)"
Write-Host "  URL:     http://127.0.0.1:17890"
Write-Host ""
Write-Host "Para desinstalar: ejecuta uninstall.bat como Administrador." -ForegroundColor DarkGray
