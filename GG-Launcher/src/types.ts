export type LauncherStatus =
  | "idle"
  | "starting"
  | "ready"
  | "stopping"
  | "stopped"
  | "error";

export interface LauncherState {
  status: LauncherStatus;
  message: string;
  appUrl: string;
}

export interface LauncherEvent {
  type: "state" | "log";
  state?: LauncherState;
  message?: string;
  level?: "info" | "error";
}

export interface ActionResult {
  ok: boolean;
  message: string;
}

export interface LauncherApi {
  start(): Promise<ActionResult>;
  stop(): Promise<ActionResult>;
  getState(): Promise<LauncherState>;
  onEvent(callback: (event: LauncherEvent) => void): () => void;
}
