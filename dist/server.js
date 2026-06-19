import Fastify from "fastify";
import cors from "@fastify/cors";
import { listWindowsPrinters, printRawWindows } from "./windows-print.js";
const PORT = Number(process.env.POS_BRIDGE_PORT ?? 17890);
const HOST = process.env.POS_BRIDGE_HOST ?? "127.0.0.1";
const app = Fastify({ logger: true });
await app.register(cors, {
    origin: true,
    methods: ["GET", "POST", "OPTIONS"],
});
app.get("/health", async () => ({
    ok: true,
    service: "pos-bridge",
    version: "1.0.0",
    platform: process.platform,
}));
app.get("/printers", async (_req, reply) => {
    if (process.platform !== "win32") {
        return reply.status(501).send({
            error: "Solo Windows está soportado por ahora",
        });
    }
    const printers = await listWindowsPrinters();
    return { printers };
});
app.post("/print", async (req, reply) => {
    if (process.platform !== "win32") {
        return reply.status(501).send({
            error: "Solo Windows está soportado por ahora",
        });
    }
    const { printer, data, format } = req.body ?? {};
    if (!printer?.trim()) {
        return reply.status(400).send({ error: "Falta el nombre de impresora" });
    }
    if (!data) {
        return reply.status(400).send({ error: "Faltan datos de impresión" });
    }
    try {
        await printRawWindows(printer.trim(), data);
        return { ok: true, printer: printer.trim(), format: format ?? "command" };
    }
    catch (err) {
        const message = err instanceof Error ? err.message : String(err);
        req.log.error({ err, printer }, "Error al imprimir");
        return reply.status(500).send({ error: message });
    }
});
try {
    await app.listen({ port: PORT, host: HOST });
    console.log(`
  ╔══════════════════════════════════════════╗
  ║  Pos Bridge — servicio de impresión POS  ║
  ╠══════════════════════════════════════════╣
  ║  http://${HOST}:${PORT}                    ║
  ║  GET  /health   → estado                 ║
  ║  GET  /printers → listar impresoras      ║
  ║  POST /print    → imprimir RAW           ║
  ╚══════════════════════════════════════════╝
  Dejá esta ventana abierta mientras usás la app web.
  `);
}
catch (err) {
    app.log.error(err);
    process.exit(1);
}
