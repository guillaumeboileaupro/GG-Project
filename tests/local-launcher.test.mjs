import assert from "node:assert/strict";
import test from "node:test";

import {
  maskSecrets,
  matchesMode,
  normalizeUrl,
  parseComposePs,
  serviceUrl,
} from "../scripts/desktop/local-launcher/server.mjs";

test("normalise les liens avant leur ouverture dans Firefox", () => {
  assert.equal(normalizeUrl("http://localhost:8222"), "http://localhost:8222/");
  assert.equal(normalizeUrl("adresse-invalide"), "");
});

test("parse les services et ports Compose", () => {
  const service = parseComposePs(JSON.stringify({
    Service: "api",
    Name: "gg-project_api",
    State: "running",
    Health: "healthy",
    Publishers: [{
      TargetPort: 3000,
      PublishedPort: 6000,
      Protocol: "tcp",
    }],
  }))[0];
  assert.equal(service.name, "api");
  assert.equal(service.ports[0].external, 6000);
});

test("construit les URL web et exclut MongoDB", () => {
  assert.equal(
    serviceUrl({ name: "front" }, { internal: 4200, external: 4200 }),
    "http://localhost:4200",
  );
  assert.equal(
    serviceUrl({ name: "mongo" }, { internal: 27017, external: 27021 }),
    null,
  );
  assert.equal(
    serviceUrl({ name: "api" }, { internal: 3000, external: 6000 }),
    null,
  );
});

test("sépare strictement les conteneurs locaux et production", () => {
  const local = {
    configFiles: "/repo/GG-Infra/docker-compose.local.yml",
  };
  const prod = {
    configFiles: "/repo/GG-Infra/docker-compose.yml,/repo/GG-Infra/docker-compose.prod.yml",
  };
  assert.equal(matchesMode(local, false), true);
  assert.equal(matchesMode(local, true), false);
  assert.equal(matchesMode(prod, false), false);
  assert.equal(matchesMode(prod, true), true);
});

test("masque les secrets", () => {
  const output = maskSecrets("PORT=3000\nJWT_SECRET=abc\nAPI_KEY: xyz");
  assert.match(output, /PORT=3000/);
  assert.doesNotMatch(output, /abc|xyz/);
});
