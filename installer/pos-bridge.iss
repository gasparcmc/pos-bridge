; Compilar con Inno Setup 6+: iscc pos-bridge.iss
; Genera: output\PosBridge-Setup.exe

#define MyAppName "Pos Bridge"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "Pos Bridge"
#define MyAppURL "http://127.0.0.1:17890"

[Setup]
AppId={{A7B3C9D1-4E5F-6789-ABCD-EF0123456789}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\PosBridge
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
OutputDir=output
OutputBaseFilename=PosBridge-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=admin
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Files]
Source: "..\package.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\package-lock.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\tsconfig.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\src\*"; DestDir: "{app}\src"; Flags: ignoreversion recursesubdirs
Source: "..\scripts\*"; DestDir: "{app}\scripts"; Flags: ignoreversion recursesubdirs
Source: "install.ps1"; DestDir: "{app}\installer"; Flags: ignoreversion
Source: "uninstall.ps1"; DestDir: "{app}\installer"; Flags: ignoreversion
Source: "Start-PosBridge.vbs"; DestDir: "{app}"; Flags: ignoreversion

[Run]
Filename: "powershell.exe"; \
  Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\installer\install.ps1"" -InstallDir ""{app}"" -SkipCopy"; \
  StatusMsg: "Instalando dependencias y configurando inicio automático..."; \
  Flags: runhidden waituntilterminated

[UninstallRun]
Filename: "powershell.exe"; \
  Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\installer\uninstall.ps1"" -InstallDir ""{app}"""; \
  Flags: runhidden waituntilterminated

[Icons]
Name: "{group}\Verificar servicio (health)"; Filename: "http://127.0.0.1:17890/health"
Name: "{group}\Desinstalar {#MyAppName}"; Filename: "{uninstallexe}"

[Messages]
SetupAppTitle=Instalador {#MyAppName}
FinishedLabel=Pos Bridge quedó instalado y se iniciará automáticamente al iniciar sesión en Windows.
