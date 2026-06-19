@echo off
setlocal
title Instalador Pos Bridge

:: Elevar a Administrador si hace falta
net session >nul 2>&1
if %errorLevel% neq 0 (
  echo Solicitando permisos de Administrador...
  powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)

echo.
echo Instalando Pos Bridge...
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
set EXIT_CODE=%ERRORLEVEL%

echo.
if %EXIT_CODE% neq 0 (
  echo La instalacion fallo con codigo %EXIT_CODE%.
) else (
  echo Instalacion finalizada.
)
echo.
pause
exit /b %EXIT_CODE%
