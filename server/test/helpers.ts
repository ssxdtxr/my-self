import type { AddressInfo } from "node:net";
import type { Server } from "node:http";
import { after } from "node:test";
import { createApp } from "../src/app.ts";
import { seedBooks, type ScenarioName } from "../src/scenarios.ts";
import { withXP } from "../src/shelf.ts";
import { MemoryStore } from "../src/store.ts";

export const TODAY = "2026-12-16";

export interface Client {
  request(method: string, path: string, body?: unknown, headers?: Record<string, string>): Promise<{ status: number; body: any }>;
  store: MemoryStore;
}

/** Starts the API on a random port for one reader whose shelf is the scenario's seed; stops after the file. */
export async function serve(scenario: ScenarioName = "demo", today = TODAY, server?: Server): Promise<Client> {
  const store = new MemoryStore();
  store.replace("reader", withXP(seedBooks(scenario, today), today));
  const app = server ?? createApp({ store, authenticate: () => "reader", newID: () => "new", now: () => new Date(`${today}T12:00:00Z`) });
  return listen(app, store, today);
}

export async function listen(app: Server, store: MemoryStore, today = TODAY): Promise<Client> {
  await new Promise<void>((resolve) => app.listen(0, "127.0.0.1", resolve));
  after(() => app.close());
  const base = `http://127.0.0.1:${(app.address() as AddressInfo).port}`;
  return {
    store,
    async request(method, path, body, headers = {}) {
      const response = await fetch(base + path, {
        method,
        headers: { "x-local-date": today, ...(body === undefined ? {} : { "content-type": "application/json" }), ...headers },
        body: body === undefined ? undefined : typeof body === "string" ? body : JSON.stringify(body),
      });
      const text = await response.text();
      return { status: response.status, body: text ? JSON.parse(text) : null };
    },
  };
}
