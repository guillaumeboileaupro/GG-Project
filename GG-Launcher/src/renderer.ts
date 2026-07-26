import type { LauncherEvent, LauncherState } from "./types";

function requiredElement<T extends Element>(selector: string): T {
  const element = document.querySelector<T>(selector);
  if (!element) {
    throw new Error(`Élément introuvable : ${selector}`);
  }
  return element;
}

const statusBadge = requiredElement<HTMLSpanElement>("#status-badge");
const statusMessage = requiredElement<HTMLParagraphElement>("#status-message");
const appUrl = requiredElement<HTMLParagraphElement>("#app-url");
const progress = requiredElement<HTMLDivElement>("#progress");
const startButton = requiredElement<HTMLButtonElement>("#start-button");
const stopButton = requiredElement<HTMLButtonElement>("#stop-button");
const logs = requiredElement<HTMLPreElement>("#logs");
const logsToggle = requiredElement<HTMLButtonElement>("#logs-toggle");
const logsPanel = requiredElement<HTMLElement>("#logs-panel");

function appendLog(message: string, level: "info" | "error" = "info"): void {
  const line = document.createElement("span");
  line.className = level === "error" ? "log-line log-error" : "log-line";
  line.textContent = `${message}\n`;
  logs.append(line);
  logs.scrollTop = logs.scrollHeight;
}

function applyState(state: LauncherState): void {
  statusBadge.dataset.status = state.status;
  statusBadge.textContent =
    {
      idle: "Prêt",
      starting: "Démarrage",
      ready: "Ouvert",
      stopping: "Arrêt",
      stopped: "Arrêté",
      error: "Erreur",
    }[state.status];

  statusMessage.textContent = state.message;
  appUrl.textContent = state.appUrl;

  const busy = state.status === "starting" || state.status === "stopping";
  progress.hidden = !busy;
  startButton.disabled = busy || state.status === "ready";
  stopButton.disabled = busy || state.status === "idle" || state.status === "stopped";
}

function handleEvent(event: LauncherEvent): void {
  if (event.type === "state" && event.state) {
    applyState(event.state);
    return;
  }

  if (event.type === "log" && event.message) {
    appendLog(event.message, event.level);
  }
}

startButton.addEventListener("click", () => {
  appendLog("Démarrage demandé depuis l'interface.");
  void window.ggLauncher.start().then((result) => {
    if (!result.ok) {
      appendLog(result.message, "error");
    }
  });
});

stopButton.addEventListener("click", () => {
  appendLog("Arrêt demandé depuis l'interface.");
  void window.ggLauncher.stop().then((result) => {
    appendLog(result.message, result.ok ? "info" : "error");
  });
});

logsToggle.addEventListener("click", () => {
  const isHidden = logsPanel.hidden;
  logsPanel.hidden = !isHidden;
  logsToggle.setAttribute("aria-expanded", String(isHidden));
  logsToggle.textContent = isHidden ? "Masquer les détails" : "Afficher les détails";
});

window.ggLauncher.onEvent(handleEvent);
void window.ggLauncher.getState().then(applyState);
