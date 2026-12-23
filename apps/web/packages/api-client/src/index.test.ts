import assert from "node:assert/strict";
import test from "node:test";
import { createSprintXClient, normalizeBaseUrl } from "./index.ts";

test("normalizeBaseUrl removes trailing slashes", () => {
  assert.equal(normalizeBaseUrl("http://localhost:8000/api/v1///"), "http://localhost:8000/api/v1");
});

test("createSprintXClient calls /health and parses response", async () => {
  let calledUrl = "";
  const client = createSprintXClient({
    baseUrl: "http://localhost:8000/api/v1/",
    fetchImpl: async (input) => {
      calledUrl = String(input);
      return new Response(
        JSON.stringify({
          status: "ok",
          service: "sprintx-api",
          environment: "test",
          version: "0.1.0",
        }),
        { status: 200, headers: { "Content-Type": "application/json" } },
      );
    },
  });

  const health = await client.getHealth();
  assert.equal(calledUrl, "http://localhost:8000/api/v1/health");
  assert.equal(health.status, "ok");
  assert.equal(health.service, "sprintx-api");
});
