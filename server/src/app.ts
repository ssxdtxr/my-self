// The HTTP API of docs/api.md. `createApp` builds a request handler over a store and a clock, so tests run it
// in-process on a random port.

import { createServer, type IncomingMessage, type Server, type ServerResponse } from "node:http";
import { APIError } from "./contracts.ts";
import { readerToday, utcToday } from "./dates.ts";
import { readJSON, sendEmpty, sendError, sendJSON } from "./http.ts";
import { Shelf } from "./shelf.ts";
import type { BookStore } from "./store.ts";

export interface AppOptions {
  store: BookStore;
  /** Resolves the reader of a request; throws `unauthorized` when there is none. */
  authenticate: (request: IncomingMessage) => string;
  /** Extra routes tried first (accounts); return true when handled. */
  extra?: (request: IncomingMessage, response: ServerResponse, path: string) => Promise<boolean>;
  now?: () => Date;
  newID?: () => string;
}

export function createApp(options: AppOptions): Server {
  return createServer((request, response) => {
    handle(options, request, response).catch((error) => sendError(response, error));
  });
}

async function handle(options: AppOptions, request: IncomingMessage, response: ServerResponse): Promise<void> {
  const url = new URL(request.url ?? "/", "http://localhost");
  const path = url.pathname.replace(/\/+$/, "") || "/";
  const method = request.method ?? "GET";

  if (method === "GET" && path === "/api/health") return sendJSON(response, 200, { ok: true });
  if (options.extra && (await options.extra(request, response, path))) return;
  if (!path.startsWith("/api/")) throw new APIError("not_found", "Нет такого адреса");

  const reader = options.authenticate(request);
  const header = request.headers["x-local-date"];
  const today = readerToday(Array.isArray(header) ? header[0] : header, utcToday(options.now?.()));
  const shelf = new Shelf(options.store, reader, today, options.newID);

  const route = `${method} ${path}`;
  switch (route) {
    case "GET /api/summary":
      return sendJSON(response, 200, shelf.summary());
    case "POST /api/example":
      return sendJSON(response, 200, shelf.loadExample());
    case "GET /api/books":
      return sendJSON(response, 200, shelf.listBooks(url.searchParams.get("query") ?? undefined));
    case "POST /api/books/preview":
      return sendJSON(response, 200, shelf.previewBook(await readJSON(request)));
    case "POST /api/books":
      return sendJSON(response, 201, shelf.addBook(await readJSON(request)));
    case "GET /api/authors":
      return sendJSON(response, 200, shelf.listAuthors());
    case "GET /api/achievements":
      return sendJSON(response, 200, shelf.listAchievements());
  }
  const book = /^\/api\/books\/([^/]+)$/.exec(path);
  if (method === "DELETE" && book) {
    shelf.deleteBook(decodeURIComponent(book[1]));
    return sendEmpty(response);
  }
  throw new APIError("not_found", "Нет такого адреса");
}
