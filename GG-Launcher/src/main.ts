import { spawn } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import http from "node:http";
import https from "node:https";
import path from "node:path";
import { URL } from "node:url";

import { app, BrowserWindow, ipcMain } from "electron";

import type {
  ActionResult,
  LauncherEvent,
  LauncherState,
} from "./types";

const repositoryRoot = path.resolve(__dirname, "../..");
const launcherRoot = path.join(repositoryRoot, "GG-Launcher");
const launcherHtml = path.join(__dirname, "index.html");
const preloadScript = path.join(__dirname, "preload.js");

let mainWindow: BrowserWindow | null = null;
let launchedStack = false;
let shutdownInProgress = false;
let activeOperation: Promise<ActionResult> | null = null;

const appUrl = resolveAppUrl();
let launcherState: LauncherState = {
  status: "idle",
  message: "Prêt à lancer GG-Project",
  appUrl,
};

function resolveAppUrl(): string {
  const localEnv = path.join(repositoryRoot, "GG-Infra", ".env.local");
  const defaultEnv = path.join(repositoryRoot, "GG-Infra", ".env");
  const envFile = existsSync(localEnv) ? localEnv : defaultEnv;

  if (!existsSync(envFile)) {
    return "http://localhost:4200";
  }

  const line = readFileSync(envFile, "utf8")
    .split(/\r?\n/u)
    .find((entry) => entry.trim().startsWith("FRONTEND_BASE_URL="));

  if (!line) {
    return "http://localhost:4200";
  }

  const value = line.slice(line.indexOf("=") + 1).trim();
  return value.replace(/^['"]|['"]$/gu, "") || "http://localhost:4200";
}

function sendEvent(event: LauncherEvent): void {
  if (mainWindow && !mainWindow.isDestroyed()) {
    mainWindow.webContents.send("launcher:event", event);
  }
}

function updateState(next: LauncherState): void {
  launcherState = next;
  sendEvent({ type: "state", state: launcherState });
}

function appendLog(message: string, level: "info" | "error" = "info"): void {
  const cleanMessage = message.trim();
  if (cleanMessage.length > 0) {
    sendEvent({ type: "log", message: cleanMessage, level });
  }
}

function runCommand(command: string, args: readonly string[]): Promise<void> {
  return new Promise((resolve, reject) => {
    appendLog(`$ ${command} ${args.join(" ")}`);

    const child = spawn(command, [...args], {
      cwd: repositoryRoot,
      env: process.env,
      stdio: ["ignore", "pipe", "pipe"],
    });

    child.stdout.setEncoding("utf8");
    child.stderr.setEncoding("utf8");

    child.stdout.on("data", (chunk: string) => {
      for (const line of chunk.split(/\r?\n/u)) {
        appendLog(line);
      }
    });

    child.stderr.on("data", (chunk: string) => {
      for (const line of chunk.split(/\r?\n/u)) {
        appendLog(line, "error");
      }
    });

    child.on("error", (error) => {
      reject(error);
    });

    child.on("close", (code) => {
      if (code === 0) {
        resolve();
        return;
      }

      reject(
        new Error(
          `${command} ${args.join(" ")} a échoué avec le code ${String(code)}`,
        ),
      );
    });
  });
}

function checkUrl(urlValue: string, timeoutMs = 2_000): Promise<boolean> {
  return new Promise((resolve) => {
    const parsedUrl = new URL(urlValue);
    const transport = parsedUrl.protocol === "https:" ? https : http;

    const request = transport.get(parsedUrl, (response) => {
      response.resume();
      resolve((response.statusCode ?? 500) < 500);
    });

    request.setTimeout(timeoutMs, () => {
      request.destroy();
      resolve(false);
    });

    request.on("error", () => {
      resolve(false);
    });
  });
}

async function waitForUrl(urlValue: string, timeoutMs = 180_000): Promise<void> {
  const deadline = Date.now() + timeoutMs;

  while (Date.now() < deadline) {
    if (await checkUrl(urlValue)) {
      return;
    }

    await new Promise<void>((resolve) => {
      setTimeout(resolve, 2_000);
    });
  }

  throw new Error(`Délai dépassé en attendant ${urlValue}`);
}

async function displayApplication(): Promise<void> {
  if (!mainWindow || mainWindow.isDestroyed()) {
    return;
  }

  mainWindow.setMinimumSize(900, 650);
  mainWindow.setSize(1280, 820, true);
  mainWindow.center();
  await mainWindow.loadURL(appUrl);
}

async function displayLauncher(): Promise<void> {
  if (!mainWindow || mainWindow.isDestroyed()) {
    return;
  }

  mainWindow.setMinimumSize(620, 560);
  mainWindow.setSize(680, 620, true);
  mainWindow.center();
  await mainWindow.loadFile(launcherHtml);
}

async function startApplication(): Promise<ActionResult> {
  if (launcherState.status === "starting") {
    return { ok: false, message: "Le démarrage est déjà en cours" };
  }

  try {
    updateState({
      status: "starting",
      message: "Vérification de GG-Project...",
      appUrl,
    });

    if (!(await checkUrl(appUrl))) {
      updateState({
        status: "starting",
        message: "Démarrage des services Docker...",
        appUrl,
      });
      await runCommand("make", ["up-front"]);
      launchedStack = true;

      updateState({
        status: "starting",
        message: "Contrôle de sécurité...",
        appUrl,
      });
      await runCommand("make", ["security-audit"]);

      updateState({
        status: "starting",
        message: "Attente de l'interface web...",
        appUrl,
      });
      await waitForUrl(appUrl);
    }

    updateState({
      status: "ready",
      message: "GG-Project est prêt",
      appUrl,
    });
    await displayApplication();

    return { ok: true, message: "GG-Project est lancé" };
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : String(error);
    appendLog(message, "error");
    updateState({ status: "error", message, appUrl });
    return { ok: false, message };
  }
}

async function stopApplication(): Promise<ActionResult> {
  if (launcherState.status === "stopping") {
    return { ok: false, message: "L'arrêt est déjà en cours" };
  }

  try {
    updateState({
      status: "stopping",
      message: "Arrêt des services GG-Project...",
      appUrl,
    });
    await runCommand("make", ["down"]);
    launchedStack = false;
    await displayLauncher();
    updateState({
      status: "stopped",
      message: "Services arrêtés",
      appUrl,
    });
    return { ok: true, message: "Les services sont arrêtés" };
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : String(error);
    appendLog(message, "error");
    updateState({ status: "error", message, appUrl });
    return { ok: false, message };
  }
}

function createWindow(): void {
  mainWindow = new BrowserWindow({
    width: 680,
    height: 620,
    minWidth: 620,
    minHeight: 560,
    show: false,
    title: "GG-Project Local",
    backgroundColor: "#111827",
    webPreferences: {
      preload: preloadScript,
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true,
    },
  });

  mainWindow.once("ready-to-show", () => {
    mainWindow?.show();
  });

  mainWindow.on("close", (event) => {
    if (!launchedStack || shutdownInProgress) {
      return;
    }

    event.preventDefault();
    shutdownInProgress = true;
    updateState({
      status: "stopping",
      message: "Arrêt propre des services avant fermeture...",
      appUrl,
    });

    void runCommand("make", ["down"]).finally(() => {
      launchedStack = false;
      mainWindow?.destroy();
      app.quit();
    });
  });

  void displayLauncher();
}

ipcMain.handle("launcher:start", async (): Promise<ActionResult> => {
  if (!activeOperation) {
    activeOperation = startApplication().finally(() => {
      activeOperation = null;
    });
  }
  return activeOperation;
});

ipcMain.handle("launcher:stop", async (): Promise<ActionResult> => {
  if (!activeOperation) {
    activeOperation = stopApplication().finally(() => {
      activeOperation = null;
    });
  }
  return activeOperation;
});

ipcMain.handle("launcher:state", (): LauncherState => launcherState);

app.setName("GG-Project Local");
if (process.platform === "linux") {
  app.setDesktopName("gg-project-local.desktop");
}

void app.whenReady().then(() => {
  createWindow();

  app.on("activate", () => {
    if (BrowserWindow.getAllWindows().length === 0) {
      createWindow();
    }
  });
});

app.on("window-all-closed", () => {
  if (process.platform !== "darwin" && !launchedStack) {
    app.quit();
  }
});
