import { contextBridge, ipcRenderer } from "electron";

import type {
  ActionResult,
  LauncherApi,
  LauncherEvent,
  LauncherState,
} from "./types";

const api: LauncherApi = {
  start: () => ipcRenderer.invoke("launcher:start") as Promise<ActionResult>,
  stop: () => ipcRenderer.invoke("launcher:stop") as Promise<ActionResult>,
  getState: () => ipcRenderer.invoke("launcher:state") as Promise<LauncherState>,
  onEvent: (callback: (event: LauncherEvent) => void) => {
    const listener = (_event: Electron.IpcRendererEvent, payload: LauncherEvent) => {
      callback(payload);
    };

    ipcRenderer.on("launcher:event", listener);
    return () => {
      ipcRenderer.removeListener("launcher:event", listener);
    };
  },
};

if (window.location.protocol === "file:") {
  contextBridge.exposeInMainWorld("ggLauncher", api);
}
