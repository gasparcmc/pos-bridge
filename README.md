# Pos Bridge

Servicio local liviano para imprimir tickets ESC/POS desde el navegador hacia impresoras térmicas en Windows. 

## Requisitos

- Windows 10/11
- Node.js 18+
- Impresora POS instalada en Windows (nombre exacto en Configuración → Impresoras)

## Uso

```bash
cd pos-bridge
npm install
npm start
```

El servicio queda en `http://127.0.0.1:17890`.

### Endpoints

| Método | Ruta        | Descripción                          |
|--------|-------------|--------------------------------------|
| GET    | `/health`   | Ver si el servicio está activo       |
| GET    | `/printers` | Lista impresoras del sistema         |
| POST   | `/print`    | Envía datos RAW a una impresora      |

Ejemplo de impresión:

```json
POST /print
{
  "printer": "EPSON TM-T20",
  "data": "\u001b@\u001ba\u0001Hola\n\n\n\u001dV\u0000",
  "format": "command"
}
```

Variable opcional en `.env.local`:

```
NEXT_PUBLIC_POS_BRIDGE_URL=http://127.0.0.1:17890
```

## Nombre de impresora

En **Parámetros → Impresoras** registrá el nombre **exacto** que devuelve:

```bash
curl http://127.0.0.1:17890/printers
```

o el que ves en Windows en "Impresoras y escáneres".

## Instalador para Windows (recomendado en producción)

El instalador copia Pos Bridge a `C:\Program Files\PosBridge`, instala dependencias, compila el servicio y crea una **tarea programada** que lo inicia al **iniciar sesión** en Windows (sin ventana de consola).

### Opción A — Instalador rápido (desde el código fuente)

1. Abrí `pos-bridge\installer\install.bat` como Administrador (clic derecho → Ejecutar como administrador).
2. Si no tenés Node.js, el instalador intentará instalarlo con `winget`.
3. Al finalizar, el servicio queda en `http://127.0.0.1:17890`.

Para desinstalar: `installer\uninstall.bat` (como Administrador).

### Opción B — Generar un `.exe` con Inno Setup

1. Instalá [Inno Setup 6+](https://jrsoftware.org/isinfo.php).
2. Abrí `pos-bridge\installer\pos-bridge.iss` y compilá (Build → Compile).
3. El instalador queda en `installer\output\PosBridge-Setup.exe`.
4. Ejecutalo en la PC del mostrador como Administrador.

### Qué hace el instalador

| Paso | Descripción |
|------|-------------|
| Node.js | Verifica Node 18+; si falta, lo instala con winget |
| Copia | Archivos a `C:\Program Files\PosBridge` |
| Build | `npm ci` → `npm run build` → `npm prune --omit=dev` |
| Tarea | Crea `PosBridge` en el Programador de tareas (al iniciar sesión) |
| Arranque | Lanza el servicio oculto vía `Start-PosBridge.vbs` |

### Comandos manuales (PowerShell como Admin)

```powershell
cd pos-bridge\installer
.\install.ps1
# Desinstalar:
.\uninstall.ps1
```

Parámetros opcionales de `install.ps1`:

```powershell
.\install.ps1 -InstallDir "D:\PosBridge" -TaskName "PosBridge"
```

## Inicio automático manual (alternativa)

Creá un acceso directo a `npm start` en la carpeta `pos-bridge` y colocalo en:

`shell:startup` (Win+R → `shell:startup`)
