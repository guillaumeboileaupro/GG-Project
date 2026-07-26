import type { LauncherApi } from "./types";

declare global {
  interface Window {
    ggLauncher: LauncherApi;
  }
}

export {};
