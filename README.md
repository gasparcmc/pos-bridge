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

## Inicio automático (opcional)

Creá un acceso directo a `npm start` en la carpeta `pos-bridge` y colocalo en:

`shell:startup` (Win+R → `shell:startup`)
