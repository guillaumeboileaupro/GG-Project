import assert from "node:assert/strict";
import test from "node:test";

import {
  maskSecrets,
  parseComposePs,
  serviceUrl,
} from "../scripts/desktop/local-launcher/server.mjs";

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
    serviceUrl({ name: "api" }, { internal: 3000, external: 6000 }),
    "http://localhost:6000",
  );
  assert.equal(
    serviceUrl({ name: "mongo" }, { internal: 27017, external: 27021 }),
    null,
  );
});

test("masque les secrets", () => {
  const output = maskSecrets("PORT=3000\nJWT_SECRET=abc\nAPI_KEY: xyz");
  assert.match(output, /PORT=3000/);
  assert.doesNotMatch(output, /abc|xyz/);
});
