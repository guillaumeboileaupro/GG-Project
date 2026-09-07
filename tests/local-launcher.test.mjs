import assert from "node:assert/strict";
import {
  chmodSync,
  mkdtempSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, before, test } from "node:test";

import {
  command,
  launch,
  maskSecrets,
  matchesMode,
  normalizeUrl,
  officialServiceLogo,
  openFirefox,
  parseComposePs,
  server,
  serviceLogo,
  serviceUrl,
  startAction,
  status,
} from "../scripts/desktop/local-launcher/server.mjs";

const tools = mkdtempSync(join(tmpdir(), "gg-launcher-test-"));
const originalPath = process.env.PATH;
let baseUrl;

function executable(name, body) {
  const target = join(tools, name);
  writeFileSync(target, `#!/bin/sh\n${body}\n`);
  chmodSync(target, 0o755);
}

function dockerFixture(port = 4200) {
  executable("docker", `
case "$*" in
  *"config --services"*) printf "front\\napi\\nmissing\\n" ;;
  *"ps --all --format json"*)
    printf '%s\\n' '{"Service":"front","Name":"gg_front","Labels":"docker-compose.local.yml","State":"running","Health":"healthy","Publishers":[{"TargetPort":4200,"PublishedPort":${port},"Protocol":"tcp"}]}'
    printf '%s\\n' '{"Service":"api","Name":"gg_api","Labels":{"file":"docker-compose.local.yml"},"State":"exited","Health":"unhealthy","Publishers":[{"TargetPort":443,"PublishedPort":8443}]}'
    ;;
  *"logs"*) printf "journal du service" ;;
  *) printf "docker inconnu" >&2; exit 7 ;;
esac`);
}

async function request(path, options) {
  const response = await fetch(`${baseUrl}${path}`, options);
  const contentType = response.headers.get("content-type") || "";
  return {
    response,
    body: contentType.includes("application/json")
      ? await response.json()
      : await response.text(),
  };
}

before(async () => {
  process.env.PATH = `${tools}:${originalPath}`;
  dockerFixture();
  executable("firefox", "exit 0");
  executable("make", `
sleep 0.1
if [ "$1" = "print-api-env" ]; then
  printf "PORT=3000\\nJWT_SECRET=secret\\n"
else
  printf "commande $1 terminée\\n"
fi`);
  let started;
  const listening = new Promise((resolve) => {
    started = resolve;
    server.once("listening", resolve);
  });
  launch({ exit: () => started() });
  await listening;
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  if (server.listening) {
    await new Promise((resolve) => server.close(resolve));
  }
  process.env.PATH = originalPath;
  rmSync(tools, { recursive: true, force: true });
});

test("normalise uniquement les URL valides", () => {
  assert.equal(normalizeUrl("http://localhost:8222"), "http://localhost:8222/");
  assert.equal(normalizeUrl("adresse-invalide"), "");
});

test("exécute une commande et restitue aussi ses erreurs", () => {
  assert.deepEqual(command("sh", ["-c", "printf ok"]), { code: 0, output: "ok" });
  const failure = command("sh", ["-c", "printf erreur >&2; exit 4"]);
  assert.equal(failure.code, 4);
  assert.match(failure.output, /erreur/);
  assert.equal(command("commande-introuvable", []).code, 1);
});

test("parse les sorties Compose valides et ignore les lignes invalides", () => {
  const parsed = parseComposePs([
    JSON.stringify({
      Service: "api",
      Name: "gg_api",
      Labels: { compose: "local" },
      State: "running",
      Publishers: [{ TargetPort: 3000, PublishedPort: 6001 }],
    }),
    JSON.stringify({ Name: "fallback", Labels: null }),
    "invalide",
  ].join("\n"));
  assert.equal(parsed.length, 2);
  assert.deepEqual(parsed[0].ports[0], {
    internal: 3000,
    external: 6001,
    protocol: "tcp",
  });
  assert.equal(parsed[1].name, "fallback");
  assert.equal(parsed[1].state, "unknown");
  assert.equal(parsed[1].health, "—");
});

test("construit seulement les URL HTTP ouvrables par Firefox", () => {
  assert.equal(serviceUrl({ name: "front" }, { internal: 4200, external: 4200 }),
    "http://localhost:4200");
  assert.equal(serviceUrl({ name: "secure" }, { internal: 443, external: 8443 }),
    "https://localhost:8443");
  for (const name of ["mongo", "redis", "docker-proxy"]) {
    assert.equal(serviceUrl({ name }, { internal: 80, external: 8080 }), null);
  }
  assert.equal(serviceUrl({ name: "api" }, { internal: 3000, external: 6000 }), null);
  assert.equal(serviceUrl({ name: "api" }, { internal: 3000, external: null }), null);
});

test("sépare strictement les conteneurs locaux et production", () => {
  const local = { configFiles: "/repo/GG-Infra/docker-compose.local.yml" };
  const prod = {
    configFiles: "/repo/GG-Infra/docker-compose.yml,/repo/GG-Infra/docker-compose.prod.yml",
  };
  assert.equal(matchesMode(local, false), true);
  assert.equal(matchesMode(local, true), false);
  assert.equal(matchesMode(prod, false), false);
  assert.equal(matchesMode(prod, true), true);
});

test("masque les différentes formes de secrets sans altérer le reste", () => {
  const output = maskSecrets(
    "PORT=3000\n JWT_SECRET = abc\nAPI-KEY: xyz\ncredential=hidden\ntexte libre",
  );
  assert.match(output, /PORT=3000/);
  assert.match(output, /texte libre/);
  assert.doesNotMatch(output, /abc|xyz|hidden/);
});

test("produit les logos officiels et de repli", () => {
  for (const name of [
    "dozzle", "mongo", "redis", "docker-proxy", "vaultwarden", "traefik",
    "mailu", "front", "front-pwa",
  ]) {
    assert.match(officialServiceLogo(name), /\.svg$/);
  }
  assert.equal(officialServiceLogo("api"), null);
  for (const name of [
    "mongo", "redis", "docker", "vault", "mail", "photo", "front", "api",
    "worker", "traefik", "!!!",
  ]) {
    assert.match(serviceLogo(name), /^<svg/);
  }
});

test("calcule un état ordonné avec services actifs, absents et en échec", () => {
  const snapshot = status();
  assert.equal(snapshot.running, 1);
  assert.equal(snapshot.failed, 1);
  assert.equal(snapshot.overall, "partiellement démarré");
  assert.equal(snapshot.services[0].ports[0].url, "http://localhost:4200");
  assert.equal(snapshot.services.find(({ name }) => name === "missing").state, "absent");
  assert.deepEqual(snapshot.errors, []);
});

test("ouvre Firefox et gère une commande inconnue", async () => {
  assert.deepEqual(await openFirefox("http://localhost:4200"), {
    opened: true,
    browser: "firefox",
  });
  assert.equal(startAction("inconnue"), false);
  assert.equal(startAction("open"), true);
  rmSync(join(tools, "firefox"));
  writeFileSync(join(tools, "firefox"), "non exécutable");
  process.env.PATH = tools;
  assert.equal((await openFirefox("http://localhost:4200")).opened, false);
  process.env.PATH = `${tools}:${originalPath}`;
  executable("firefox", "exit 0");
});

test("sert le statut, l'état d'action et les ressources statiques", async () => {
  assert.equal((await request("/api/status")).body.services.length, 3);
  assert.equal((await request("/api/action")).response.status, 200);
  assert.match((await request("/api/service-logo?name=redis")).body, /<svg/);
  assert.match((await request("/api/service-logo?name=api")).body, /<svg/);
  assert.match((await request("/brand-logo.svg")).body, /<svg/);
  assert.match((await request("/")).body, /GG-Project Local/);
  assert.match((await request("/service-links.css")).response.headers.get("content-type"), /css/);
  assert.equal((await request("/server.mjs")).response.status, 200);
  assert.equal((await request("/fichier-absent")).response.status, 404);
  assert.equal((await request("/../secret")).response.status, 404);
});

test("lance une action, expose sa sortie et masque les secrets", async () => {
  assert.equal((await request("/api/run/print-api-env", { method: "POST" })).response.status, 202);
  assert.equal((await request("/api/run/doctor", { method: "POST" })).response.status, 409);
  await new Promise((resolve) => setTimeout(resolve, 150));
  const action = (await request("/api/action")).body;
  assert.equal(action.returncode, 0);
  assert.match(action.output, /\[MASQUÉ\]/);
  assert.doesNotMatch(action.output, /secret/);
  assert.equal((await request("/api/run/inconnue", { method: "POST" })).response.status, 409);
});

test("valide les services avant de retourner leurs logs", async () => {
  assert.equal((await request("/api/logs?service=inconnu")).response.status, 400);
  assert.match((await request("/api/logs?service=front&lines=9999")).body.output, /journal/);
  assert.match((await request("/api/logs?service=missing&lines=1")).body.output, /absent/);
});

test("remonte les erreurs Docker et les états totalement arrêté ou démarré", () => {
  executable("docker", "printf panne >&2; exit 8");
  const stopped = status();
  assert.equal(stopped.overall, "arrêté");
  assert.equal(stopped.errors.length, 2);

  executable("docker", `
case "$*" in
  *"config --services"*) printf "front\\n" ;;
  *"ps --all --format json"*)
    printf '%s\\n' '{"Service":"front","Name":"front","Labels":"docker-compose.local.yml","State":"running","Publishers":[]}'
    ;;
esac`);
  assert.equal(status().overall, "démarré");
  dockerFixture();
});

test("refuse une URL inconnue et ouvre une URL de service autorisée", async () => {
  assert.equal((await request(
    "/api/open-url?url=http://example.test",
    { method: "POST" },
  )).response.status, 400);
  const opened = await request(
    "/api/open-url?url=http://localhost:4200",
    { method: "POST" },
  );
  assert.equal(opened.response.status, 200);
  assert.equal(opened.body.opened, true);

  rmSync(join(tools, "firefox"));
  writeFileSync(join(tools, "firefox"), "non exécutable");
  process.env.PATH = tools;
  const failed = await request(
    "/api/open-url?url=http://localhost:4200",
    { method: "POST" },
  );
  process.env.PATH = `${tools}:${originalPath}`;
  assert.equal(failed.response.status, 500);
  executable("firefox", "exit 0");
});

test("ouvre tous les services joignables et signale ceux injoignables", async () => {
  const target = createServer((_request, response) => response.end("ok"));
  await new Promise((resolve) => target.listen(0, "127.0.0.1", resolve));
  dockerFixture(target.address().port);
  const success = await request("/api/open-all", { method: "POST" });
  assert.equal(success.body.results[0].opened, true);
  await new Promise((resolve) => target.close(resolve));

  dockerFixture(1);
  const failure = await request("/api/open-all", { method: "POST" });
  assert.equal(failure.body.results[0].opened, false);
  dockerFixture();
});

test("ferme proprement le lanceur sur demande", async () => {
  const closed = new Promise((resolve) => server.once("close", resolve));
  assert.deepEqual((await request("/api/quit", { method: "POST" })).body, {
    closing: true,
  });
  await closed;
  assert.equal(server.listening, false);
});
