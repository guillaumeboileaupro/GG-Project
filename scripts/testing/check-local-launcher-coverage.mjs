import { spawnSync } from "node:child_process";

const minimum = 95;
const tests = [
  "tests/local-launcher.test.mjs",
  "tests/local-launcher-prod.test.mjs",
];
const result = spawnSync(
  process.execPath,
  ["--test", "--experimental-test-coverage", ...tests],
  { encoding: "utf8" },
);
const output = `${result.stdout || ""}${result.stderr || ""}`;
process.stdout.write(output);

if (result.status !== 0) {
  process.exit(result.status ?? 1);
}

const row = output.split("\n").find((line) =>
  line.includes("scripts/desktop/local-launcher/server.mjs")
);
const metrics = row?.match(/\|\s*([\d.]+)\s*\|\s*([\d.]+)\s*\|\s*([\d.]+)\s*\|/);
if (!metrics) {
  console.error("Impossible de lire la couverture du lanceur local.");
  process.exit(1);
}

const [lines, branches, functions] = metrics.slice(1).map(Number);
const failures = Object.entries({ lines, branches, functions })
  .filter(([, value]) => value < minimum)
  .map(([name, value]) => `${name}: ${value}%`);
if (failures.length) {
  console.error(`Couverture inférieure à ${minimum}%: ${failures.join(", ")}`);
  process.exit(1);
}

console.log(`Couverture du lanceur validée: minimum ${minimum}% atteint.`);
