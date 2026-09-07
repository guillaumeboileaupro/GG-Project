import { execFile, execFileSync, spawn } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync } from "node:fs";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { dirname, extname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(HERE, "../../..");
const MODE = process.env.GG_LAUNCHER_MODE === "prod" ? "prod" : "local";
const IS_PROD = MODE === "prod";
const ENV_FILE = IS_PROD
  ? join(ROOT, "GG-Infra/.env.prod")
  : existsSync(join(ROOT, "GG-Infra/.env.local"))
  ? join(ROOT, "GG-Infra/.env.local")
  : join(ROOT, "GG-Infra/.env");
const LOCAL_COMPOSE_FILE = [
  "GG-Infra/docker-compose.local.yml",
  "GG-Infra/docker-compose.yml",
  "docker-compose.yml",
].map((path) => join(ROOT, path)).find(existsSync);
const COMPOSE_FILES = IS_PROD
  ? [join(ROOT, "GG-Infra/docker-compose.yml"),
     join(ROOT, "GG-Infra/docker-compose.prod.yml")]
  : [LOCAL_COMPOSE_FILE];
const COMPOSE = [
  "compose", "--env-file", ENV_FILE,
  ...COMPOSE_FILES.flatMap((file) => ["-f", file]), "--profile", "*",
];
const ACTIONS = new Map([
  ["up", ["make", [IS_PROD ? "up-prod" : "up"]]],
  ["up-front", ["make", [IS_PROD ? "up-prod" : "up-front"]]],
  ["down", ["make", [IS_PROD ? "down-prod" : "down"]]],
  ["doctor", ["make", ["doctor"]]],
  ["security-audit", ["make", ["security-audit"]]],
  ["env-audit", ["make", ["env-audit"]]],
  ["print-api-env", ["make", [IS_PROD ? "print-api-env-prod" : "print-api-env"]]],
]);
const NON_HTTP = ["mongo", "redis", "docker-proxy"];
const FIREFOX_BLOCKED_PORTS = new Set([6000]);
const MIME = new Map([
  [".html", "text/html; charset=utf-8"],
  [".css", "text/css; charset=utf-8"],
  [".js", "text/javascript; charset=utf-8"],
  [".svg", "image/svg+xml"],
]);
const state = {
  busy: false,
  command: "",
  output: `GG-Project ${IS_PROD ? "Prod" : "Local"} prêt.`,
  returncode: null,
};
let shutdownApp = () => {};

export function normalizeUrl(target) {
  try {
    return new URL(target).href;
  } catch {
    return "";
  }
}

export function openFirefox(target) {
  return new Promise((resolveOpen) => {
    const browser = spawn("firefox", ["--new-tab", target], {
      detached: true,
      stdio: "ignore",
    });
    browser.once("error", (error) => resolveOpen({ opened: false, error: error.message }));
    browser.once("spawn", () => {
      browser.unref();
      resolveOpen({ opened: true, browser: "firefox" });
    });
  });
}

export function command(file, args) {
  try {
    return {
      code: 0,
      output: execFileSync(file, args, {
        cwd: ROOT,
        encoding: "utf8",
        stdio: ["ignore", "pipe", "pipe"],
      }),
    };
  } catch (error) {
    return {
      code: error.status ?? 1,
      output: `${error.stdout ?? ""}${error.stderr ?? error.message}`,
    };
  }
}

export function maskSecrets(text) {
  return text.split("\n").map((line) => {
    const match = line.match(/^(\s*([^:=\s]+)\s*[:=]\s*)(.*)$/);
    return match && /(secret|password|passwd|token|api[-_]?key|credential)/i.test(match[2])
      ? `${match[1]}[MASQUÉ]`
      : line;
  }).join("\n");
}

export function parseComposePs(text) {
  return text.split("\n").filter(Boolean).flatMap((line) => {
    try {
      const item = JSON.parse(line);
      return [{
        name: item.Service || item.Name,
        container: item.Name || "",
        configFiles: typeof item.Labels === "string"
          ? item.Labels
          : JSON.stringify(item.Labels || {}),
        state: item.State || "unknown",
        health: item.Health || "—",
        ports: (item.Publishers || []).map((port) => ({
          internal: port.TargetPort,
          external: port.PublishedPort || null,
          protocol: port.Protocol || "tcp",
        })),
      }];
    } catch {
      return [];
    }
  });
}

export function matchesMode(service, production) {
  const marker = production
    ? "docker-compose.prod.yml"
    : (LOCAL_COMPOSE_FILE?.endsWith("docker-compose.local.yml")
      ? "docker-compose.local.yml"
      : "docker-compose.yml");
  const hasProd = service.configFiles.includes("docker-compose.prod.yml");
  return service.configFiles.includes(marker) && (production || !hasProd);
}

export function serviceUrl(service, port) {
  if (!port.external || FIREFOX_BLOCKED_PORTS.has(port.external) ||
      NON_HTTP.some((name) => service.name.includes(name))) {
    return null;
  }
  const scheme = [port.internal, port.external].includes(443) ? "https" : "http";
  return `${scheme}://localhost:${port.external}`;
}

export function status() {
  if (COMPOSE_FILES.some((file) => !file || !existsSync(file))) {
    return { services: [], errors: [`Aucun fichier Compose ${MODE}.`], running: 0,
      failed: 0, overall: "arrêté" };
  }
  const config = command("docker", [...COMPOSE, "config", "--services"]);
  const runtime = command("docker", [...COMPOSE, "ps", "--all", "--format", "json"]);
  const names = config.code === 0 ? config.output.trim().split(/\s+/).filter(Boolean) : [];
  const active = runtime.code === 0
    ? parseComposePs(runtime.output).filter((service) =>
      matchesMode(service, IS_PROD))
    : [];
  const byName = new Map(active.map((service) => [service.name, service]));
  const ordered = [...new Set([...names, ...active.map((service) => service.name)])];
  const services = ordered.map((name) => byName.get(name) || {
    name, container: "", state: "absent", health: "—", ports: [],
  });
  services.forEach((service) => service.ports.forEach((port) => {
    port.url = serviceUrl(service, port);
  }));
  const errors = [
    ...(config.code ? [config.output.trim()] : []),
    ...(runtime.code ? [runtime.output.trim()] : []),
  ].filter(Boolean);
  const running = services.filter((service) => service.state === "running").length;
  const failed = services.filter((service) =>
    ["exited", "dead"].includes(service.state) || service.health === "unhealthy"
  ).length;
  return {
    services, errors, running, failed,
    overall: !running ? "arrêté"
      : running === services.length ? "démarré" : "partiellement démarré",
  };
}

export function startAction(name) {
  if (name === "open") {
    const front = status().services
      .flatMap((service) => service.name === "front" ? service.ports : [])
      .map((port) => port.url)
      .find(Boolean) || "http://localhost:4200";
    openFirefox(front);
    state.command = `firefox --new-tab ${front}`;
    state.output = `Ouverture de ${front}`;
    state.returncode = 0;
    return true;
  }
  const action = ACTIONS.get(name);
  if (!action || state.busy) return false;
  state.busy = true;
  state.command = [action[0], ...action[1]].join(" ");
  state.output = "";
  state.returncode = null;
  execFile(action[0], action[1], { cwd: ROOT, encoding: "utf8" },
    (error, stdout, stderr) => {
      let output = `${stdout}${stderr}`;
      if (name === "print-api-env") output = maskSecrets(output);
      state.output = output || `Commande terminée (code ${error?.code ?? 0}).`;
      state.returncode = error?.code ?? 0;
      state.busy = false;
    });
  return true;
}

function json(response, payload, code = 200) {
  const body = Buffer.from(JSON.stringify(payload));
  response.writeHead(code, {
    "Content-Type": "application/json; charset=utf-8",
    "Content-Length": body.length,
    "Cache-Control": "no-store",
  });
  response.end(body);
}

export function serviceLogo(name) {
  const normalized = name.toLowerCase();
  const style = normalized.includes("mongo") ? ["#47a248", "M"]
    : normalized.includes("redis") ? ["#dc382d", "R"]
    : normalized.includes("docker") || normalized.includes("dozzle") ? ["#2496ed", "D"]
    : normalized.includes("vault") ? ["#175ddc", "V"]
    : normalized.includes("mail") ? ["#8b5cf6", "M"]
    : normalized.includes("photo") ? ["#ec4899", "AI"]
    : normalized.includes("front") ? ["#dd1b16", "F"]
    : normalized.includes("api") ? ["#48bbb4", "API"]
    : normalized.includes("worker") ? ["#f59e0b", "W"]
    : normalized.includes("traefik") ? ["#24a1c1", "T"]
    : ["#64748b", name.slice(0, 2).toUpperCase().replace(/[^A-Z0-9_-]/g, "") || "?"];
  const [color, mark] = style;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
    <rect width="48" height="48" rx="13" fill="${color}"/>
    <rect x="1" y="1" width="46" height="46" rx="12" fill="none" stroke="#fff" stroke-opacity=".2"/>
    <text x="24" y="29" text-anchor="middle" fill="#fff" font-family="sans-serif"
      font-size="${mark.length > 2 ? 12 : 18}" font-weight="700">${mark}</text>
  </svg>`;
}

export function officialServiceLogo(name) {
  const normalized = name.toLowerCase();
  const filename = normalized.includes("dozzle") ? "dozzle.svg"
    : normalized.includes("mongo") ? "mongodb.svg"
    : normalized.includes("redis") ? "redis.svg"
    : normalized.includes("docker") ? "docker.svg"
    : normalized.includes("vaultwarden") ? "vaultwarden.svg"
    : normalized.includes("traefik") ? "traefik.svg"
    : normalized.includes("mailu") ? "mailu.svg"
    : normalized === "front" || normalized.includes("front-pwa") ? "angular.svg"
    : null;
  return filename ? join(HERE, "service-logos", filename) : null;
}

export const server = createServer(async (request, response) => {
  const url = new URL(request.url, "http://127.0.0.1");
  if (request.method === "GET" && url.pathname === "/api/status") {
    json(response, status());
    return;
  }
  if (request.method === "GET" && url.pathname === "/api/action") {
    json(response, state);
    return;
  }
  if (request.method === "GET" && url.pathname === "/api/service-logo") {
    const name = url.searchParams.get("name") || "?";
    const official = officialServiceLogo(name);
    const body = official && existsSync(official)
      ? readFileSync(official)
      : Buffer.from(serviceLogo(name));
    response.writeHead(200, {
      "Content-Type": "image/svg+xml",
      "Content-Length": body.length,
      "Cache-Control": "no-store",
    });
    response.end(body);
    return;
  }
  if (request.method === "POST" && url.pathname.startsWith("/api/run/")) {
    const accepted = startAction(url.pathname.slice(9));
    json(response, { accepted }, accepted ? 202 : 409);
    return;
  }
  if (request.method === "GET" && url.pathname === "/api/logs") {
    const snapshot = status();
    const service = url.searchParams.get("service") || "";
    const lines = Math.min(1000, Math.max(10, Number(url.searchParams.get("lines")) || 200));
    if (!snapshot.services.some((item) => item.name === service)) {
      json(response, { error: "Service inconnu." }, 400);
      return;
    }
    const selected = snapshot.services.find((item) => item.name === service);
    const result = selected?.container
      ? command("docker", ["logs", `--tail=${lines}`, selected.container])
      : { code: 0, output: "Service absent pour ce mode." };
    json(response, { output: result.output, returncode: result.code });
    return;
  }
  if (request.method === "POST" && url.pathname === "/api/open-all") {
    const services = status().services;
    const urls = [...new Set(services.flatMap((service) =>
      service.ports.map((port) => port.url).filter(Boolean)
    ))];
    const results = await Promise.all(urls.map(async (target) => {
      try {
        const check = await fetch(target, { signal: AbortSignal.timeout(2000) });
        check.body?.cancel();
        const opened = await openFirefox(target);
        return { url: target, ...opened };
      } catch (error) {
        return { url: target, opened: false, error: error.message };
      }
    }));
    json(response, { results });
    return;
  }
  if (request.method === "POST" && url.pathname === "/api/open-url") {
    const target = normalizeUrl(url.searchParams.get("url") || "");
    const allowed = new Set(status().services.flatMap((service) =>
      service.ports.map((port) => normalizeUrl(port.url)).filter(Boolean)
    ));
    if (!allowed.has(target)) {
      json(response, { opened: false, error: "Adresse de service inconnue." }, 400);
      return;
    }
    const result = await openFirefox(target);
    json(response, result, result.opened ? 200 : 500);
    return;
  }
  if (request.method === "POST" && url.pathname === "/api/quit") {
    json(response, { closing: true });
    setImmediate(shutdownApp);
    return;
  }
  if (request.method === "GET" && url.pathname === "/brand-logo.svg") {
    const body = readFileSync(join(ROOT, "GG-Front/src/assets/logo-gg-project.svg"));
    response.writeHead(200, {
      "Content-Type": "image/svg+xml",
      "Content-Length": body.length,
      "Cache-Control": "no-store",
    });
    response.end(body);
    return;
  }
  if (request.method === "GET" && url.pathname === "/logo-local.svg" &&
      IS_PROD) {
    const body = readFileSync(join(HERE, "logo-prod.svg"));
    response.writeHead(200, {
      "Content-Type": "image/svg+xml",
      "Content-Length": body.length,
      "Cache-Control": "no-store",
    });
    response.end(body);
    return;
  }
  const relative = url.pathname === "/" ? "index.html" : url.pathname.slice(1);
  const target = resolve(HERE, relative);
  if (!target.startsWith(`${HERE}/`) || !existsSync(target)) {
    response.writeHead(404).end();
    return;
  }
  let body = readFileSync(target);
  if (IS_PROD && relative === "index.html") {
    body = Buffer.from(body.toString()
      .replaceAll("GG-Project Local", "GG-Project Prod")
      .replace("<span>LOCAL</span>", "<span>PROD</span>")
      .replace("<body>", "<body data-mode=\"prod\">"));
  }
  response.writeHead(200, {
    "Content-Type": MIME.get(extname(target)) || "application/octet-stream",
    "Content-Length": body.length,
  });
  response.end(body);
});

export function launch({ exit = (code) => process.exit(code) } = {}) {
  server.listen(0, "127.0.0.1", () => {
    let closing = false;
    const cleanup = () => {
      if (closing) return;
      closing = true;
      server.close(() => {
        exit(0);
      });
    };
    shutdownApp = cleanup;
    process.once("SIGTERM", cleanup);
    process.once("SIGINT", cleanup);
    process.stdout.write(`http://127.0.0.1:${server.address().port}\n`);
  });
}

if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) {
  launch();
}
