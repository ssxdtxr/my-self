// Small HTTP helpers: JSON bodies, JSON errors.

import type { IncomingMessage, ServerResponse } from "node:http";
import { APIError } from "./contracts.ts";

const STATUS: Record<APIError["code"], number> = {
  validation: 400,
  unauthorized: 401,
  not_found: 404,
  unavailable: 503,
  server: 500,
  network: 502,
};

const MAX_BODY = 64 * 1024;

export async function readJSON(request: IncomingMessage): Promise<unknown> {
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const chunk of request) {
    size += (chunk as Buffer).length;
    if (size > MAX_BODY) throw new APIError("validation", "Слишком большой запрос");
    chunks.push(chunk as Buffer);
  }
  const text = Buffer.concat(chunks).toString("utf8");
  if (!text) return {};
  try {
    return JSON.parse(text);
  } catch {
    throw new APIError("validation", "Запрос не в формате JSON");
  }
}

export function sendJSON(response: ServerResponse, status: number, body: unknown): void {
  const text = JSON.stringify(body);
  response.writeHead(status, { "content-type": "application/json; charset=utf-8", "content-length": Buffer.byteLength(text) });
  response.end(text);
}

export function sendEmpty(response: ServerResponse): void {
  response.writeHead(204);
  response.end();
}

export function sendError(response: ServerResponse, error: unknown): void {
  if (error instanceof APIError) {
    sendJSON(response, STATUS[error.code], { code: error.code, message: error.message });
  } else {
    console.error(error);
    sendJSON(response, 500, { code: "server", message: "Ошибка на сервере" });
  }
}
