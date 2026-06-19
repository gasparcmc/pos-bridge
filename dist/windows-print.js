import { spawn } from "node:child_process";
import path from "node:path";
import { fileURLToPath } from "node:url";
const __dirname = path.dirname(fileURLToPath(import.meta.url));
const SCRIPTS_DIR = path.join(__dirname, "..", "scripts");
function runPowerShell(scriptName, args) {
    return new Promise((resolve, reject) => {
        const scriptPath = path.join(SCRIPTS_DIR, scriptName);
        const argList = Object.entries(args).flatMap(([k, v]) => [
            `-${k}`,
            v,
        ]);
        const child = spawn("powershell.exe", [
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            scriptPath,
            ...argList,
        ], { windowsHide: true });
        let stdout = "";
        let stderr = "";
        child.stdout.on("data", (chunk) => {
            stdout += chunk.toString("utf8");
        });
        child.stderr.on("data", (chunk) => {
            stderr += chunk.toString("utf8");
        });
        child.on("close", (code) => {
            if (code === 0) {
                resolve(stdout.trim());
                return;
            }
            reject(new Error(stderr.trim() || stdout.trim() || `PowerShell salió con código ${code}`));
        });
        child.on("error", reject);
    });
}
/** Convierte string ESC/POS (con bytes \x1B…) a Buffer sin romper caracteres. */
export function escPosStringToBuffer(data) {
    return Buffer.from(data, "latin1");
}
export async function listWindowsPrinters() {
    const raw = await runPowerShell("list-printers.ps1", {});
    if (!raw)
        return [];
    const parsed = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed : [parsed];
}
export async function printRawWindows(printerName, data) {
    const base64 = escPosStringToBuffer(data).toString("base64");
    await runPowerShell("print-raw.ps1", {
        PrinterName: printerName,
        Base64Data: base64,
    });
}
