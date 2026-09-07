import assert from "node:assert/strict";
import { after, before, test } from "node:test";

process.env.GG_LAUNCHER_MODE = "prod";
const { matchesMode, server, status } = await import(
  "../scripts/desktop/local-launcher/server.mjs"
);

let baseUrl;

before(async () => {
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  await new Promise((resolve) => server.close(resolve));
});

test("charge les ressources et libellés du mode production", async () => {
  const index = await fetch(`${baseUrl}/`);
  const html = await index.text();
  assert.match(html, /GG-Project Prod/);
  assert.match(html, /data-mode="prod"/);

  const logo = await fetch(`${baseUrl}/logo-local.svg`);
  assert.equal(logo.status, 200);
  assert.match(await logo.text(), /<svg/);
});

test("utilise le marqueur Compose de production", () => {
  assert.equal(matchesMode({
    configFiles: "docker-compose.prod.yml",
  }, true), true);
  const snapshot = status();
  assert.equal(Array.isArray(snapshot.services), true);
});
