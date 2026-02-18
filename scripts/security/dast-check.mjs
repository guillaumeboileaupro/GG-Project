#!/usr/bin/env node
import crypto from "node:crypto";
import fs from "node:fs/promises";

const baseUrl = process.env.DAST_BASE_URL || "http://localhost:6000";
const now = new Date().toISOString();

const run = async (name, req, expectedStatuses, assertFn) => {
  try {
    const res = await fetch(`${baseUrl}${req.path}`, {
      method: req.method || "GET",
      headers: req.headers || {},
      body: req.body
    });
    const text = await res.text();
    const ok = expectedStatuses.includes(res.status) && (!assertFn || assertFn(res, text));
    return {
      name,
      ok,
      status: res.status,
      expectedStatuses,
      path: req.path,
      method: req.method || "GET",
      responseSnippet: text.slice(0, 500)
    };
  } catch (error) {
    return {
      name,
      ok: false,
      status: -1,
      expectedStatuses,
      path: req.path,
      method: req.method || "GET",
      responseSnippet: String(error)
    };
  }
};

const tests = [];

tests.push(
  await run(
    "NoSQLi login payload rejected",
    {
      path: "/auth/login",
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ email: { $ne: "" }, password: { $ne: "" } })
    },
    [400]
  )
);

tests.push(
  await run(
    "Weak password rejected",
    {
      path: "/auth/register",
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        email: `weak.${Date.now()}@example.com`,
        password: "weakpass",
        displayName: "Weak"
      })
    },
    [400]
  )
);

tests.push(
  await run(
    "Registration requires admin approval",
    {
      path: "/auth/register",
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        email: `dast.${Date.now()}@example.com`,
        password: "StrongPass1!",
        displayName: "DAST"
      })
    },
    [401],
    (_res, body) => body.toLowerCase().includes("pending admin approval")
  )
);

tests.push(await run("Protected /auth/me blocked when unauthenticated", { path: "/auth/me" }, [401]));
tests.push(await run("Admin endpoint blocked when unauthenticated", { path: "/admin/stats" }, [401, 403]));
tests.push(await run("Storage endpoint blocked when unauthenticated", { path: "/storage/volumes" }, [401, 403]));

tests.push(
  await run(
    "CORS preflight denied for untrusted origin",
    {
      path: "/auth/login",
      method: "OPTIONS",
      headers: {
        Origin: "https://evil.example",
        "Access-Control-Request-Method": "POST"
      }
    },
    [403],
    (_res, body) => body.toLowerCase().includes("cors origin denied")
  )
);

tests.push(
  await run(
    "CORS preflight allowed for trusted origin",
    {
      path: "/auth/login",
      method: "OPTIONS",
      headers: {
        Origin: "http://localhost:4200",
        "Access-Control-Request-Method": "POST"
      }
    },
    [204],
    (res) => res.headers.get("access-control-allow-origin") === "http://localhost:4200"
  )
);

const fakeJwt = [
  Buffer.from(JSON.stringify({ alg: "HS256", typ: "JWT" })).toString("base64url"),
  Buffer.from(
    JSON.stringify({
      sub: "507f1f77bcf86cd799439011",
      email: "ghost@example.com",
      role: "admin",
      exp: Math.floor(Date.now() / 1000) + 300
    })
  ).toString("base64url"),
  "invalid-signature"
].join(".");

tests.push(
  await run(
    "Forged JWT rejected",
    {
      path: "/auth/me",
      headers: {
        Authorization: `Bearer ${fakeJwt}`
      }
    },
    [401]
  )
);

tests.push(
  await run(
    "Security headers present",
    { path: "/weather" },
    [401, 200],
    (res) =>
      Boolean(res.headers.get("content-security-policy")) &&
      Boolean(res.headers.get("x-content-type-options")) &&
      Boolean(res.headers.get("x-frame-options"))
  )
);

const passed = tests.filter((t) => t.ok).length;
const failed = tests.filter((t) => !t.ok).length;

const report = {
  generatedAt: now,
  baseUrl,
  summary: {
    total: tests.length,
    passed,
    failed,
    status: failed === 0 ? "PASS" : "FAIL"
  },
  tests
};

const reportJson = JSON.stringify(report, null, 2);
await fs.writeFile("docs/security/dast-report.json", reportJson, "utf8");

const digest = crypto.createHash("sha256").update(reportJson).digest("hex");
await fs.writeFile("docs/security/dast-report.sha256", `${digest}  dast-report.json\n`, "utf8");

if (failed > 0) {
  process.exitCode = 1;
}
