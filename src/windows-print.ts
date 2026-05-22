import { spawn } from "node:child_process";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const SCRIPTS_DIR = path.join(__dirname, "..", "scripts");

function runPowerShell(
  scriptName: string,
  args: Record<string, string>,
): Promise<string> {
  return new Promise((resolve, reject) => {
    const scriptPath = path.join(SCRIPTS_DIR, scriptName);
    const argList = Object.entries(args).flatMap(([k, v]) => [
      `-${k}`,
      v,
    ]);

    const child = spawn(
      "powershell.exe",
      [
        "-NoProfile",
        "-ExecutionPolicy",
        "Bypass",
        "-File",
        scriptPath,
        ...argList,
      ],
      { windowsHide: true },
    );

    let stdout = "";
    let stderr = "";

    child.stdout.on("data", (chunk: Buffer) => {
      stdout += chunk.toString("utf8");
    });
    child.stderr.on("data", (chunk: Buffer) => {
      stderr += chunk.toString("utf8");
    });

    child.on("close", (code) => {
      if (code === 0) {
        resolve(stdout.trim());
        return;
      }
      reject(
        new Error(
          stderr.trim() || stdout.trim() || `PowerShell salió con código ${code}`,
        ),
      );
    });

    child.on("error", reject);
  });
}

/** Convierte string ESC/POS (con bytes \x1B…) a Buffer sin romper caracteres. */
export function escPosStringToBuffer(data: string): Buffer {
  return Buffer.from(data, "latin1");
}

export async function listWindowsPrinters(): Promise<string[]> {
  const raw = await runPowerShell("list-printers.ps1", {});
  if (!raw) return [];
  const parsed = JSON.parse(raw) as string | string[];
  return Array.isArray(parsed) ? parsed : [parsed];
}

export async function printRawWindows(
  printerName: string,
  data: string,
): Promise<void> {
  const base64 = escPosStringToBuffer(data).toString("base64");
  await runPowerShell("print-raw.ps1", {
    PrinterName: printerName,
    Base64Data: base64,
  });
}
