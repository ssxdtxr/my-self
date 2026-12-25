// Starts the server: PORT (8080) and DATABASE (./data/quest.db) from the environment.

import { Accounts } from "./accounts.ts";
import { createApp } from "./app.ts";
import { openDatabase } from "./database.ts";
import { SQLiteStore } from "./sqlite-store.ts";

const port = Number(process.env.PORT ?? 8080);
const db = openDatabase(process.env.DATABASE ?? "data/quest.db");
const accounts = new Accounts(db);
const app = createApp({
  store: new SQLiteStore(db),
  authenticate: (request) => accounts.authenticate(request),
  extra: (request, response, path) => accounts.route(request, response, path),
});

app.listen(port, () => console.log(`Книжный квест: http://localhost:${port}/api/health`));

for (const signal of ["SIGINT", "SIGTERM"] as const) {
  process.on(signal, () => {
    app.close();
    db.close();
    process.exit(0);
  });
}
