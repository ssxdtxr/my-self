// The server returns exactly the reference summaries the iOS mock is pinned to
// (ios/ReadingQuestTests/Fixtures, see MockSummaryParityTests.swift).

import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { SCENARIOS, type ScenarioName } from "../src/scenarios.ts";
import { serve } from "./helpers.ts";

const fixture = (name: string) =>
  JSON.parse(readFileSync(new URL(`../../ios/ReadingQuestTests/Fixtures/summary-${name}.json`, import.meta.url), "utf8"));

for (const scenario of Object.keys(SCENARIOS) as ScenarioName[]) {
  test(`summary of ${scenario} matches the iOS mock`, async () => {
    const client = await serve(scenario);
    const { status, body } = await client.request("GET", "/api/summary");
    assert.equal(status, 200);
    assert.deepEqual(body, fixture(scenario));
  });
}

for (const day of ["2026-12-20", "2026-12-21"]) {
  test(`demo on ${day} matches the iOS mock`, async () => {
    const client = await serve("demo", day);
    assert.deepEqual((await client.request("GET", "/api/summary")).body, fixture(`demo-${day}`));
  });
}
