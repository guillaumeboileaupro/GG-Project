"""Tkinter interface for GG-Project Local."""

from __future__ import annotations

import queue
import subprocess
import threading
import urllib.request
import webbrowser
from datetime import datetime
from tkinter import BOTH, END, LEFT, X, PhotoImage, StringVar, Tk, messagebox
from tkinter import ttk
from tkinter.scrolledtext import ScrolledText

from .core import (
    compose_base, discover_services, docker_available, mask_secrets,
    resolve_repo_root, run_command, service_url, terminate_process, unique_urls,
)

ACTIONS = {
    "Démarrer GG-Project": ("make", "up"),
    "Démarrer avec le frontend": ("make", "up-front"),
    "Ouvrir GG-Project": ("make", "open-local-app"),
    "Arrêter GG-Project": ("make", "down"),
    "Diagnostic": ("make", "doctor"),
    "Audit de sécurité": ("make", "security-audit"),
    "Audit d'environnement": ("make", "env-audit"),
    "Environnement API": ("make", "print-api-env"),
}


class Launcher:
    def __init__(self, root: Tk) -> None:
        self.root = root
        self.repo = resolve_repo_root()
        self.services = []
        self.events: queue.Queue = queue.Queue()
        self.busy = False
        self.action_process = None
        self.follow_process = None
        self.status = StringVar(value="Actualisation…")
        self.log_service = StringVar()
        self.log_lines = StringVar(value="200")
        self.action_buttons = []
        self._build()
        root.protocol("WM_DELETE_WINDOW", self.close)
        root.after(100, self._drain_events)
        self.refresh()

    def _build(self) -> None:
        self.root.title("GG-Project Local")
        self.root.geometry("1100x760")
        self.root.minsize(920, 640)
        self._configure_brand_theme()
        header = ttk.Frame(self.root, style="Header.TFrame", padding=(18, 10))
        header.pack(fill=X)
        logo_path = (
            self.repo
            / "GG-Front/src/assets/favicon/android-chrome-512x512.png"
        )
        self.logo_image = PhotoImage(file=logo_path).subsample(8, 8)
        self.app_icon = PhotoImage(file=logo_path)
        self.root.iconphoto(True, self.app_icon)
        ttk.Label(
            header, image=self.logo_image, style="Header.TLabel"
        ).pack(side=LEFT, padx=(0, 12))
        brand = ttk.Frame(header, style="Header.TFrame")
        brand.pack(side=LEFT)
        ttk.Label(
            brand, text="GG-Project", style="Brand.TLabel"
        ).pack(anchor="w")
        ttk.Label(
            brand, text="LOCAL CONTROL CENTER", style="BrandSub.TLabel"
        ).pack(anchor="w")
        tabs = ttk.Notebook(self.root)
        tabs.pack(fill=BOTH, expand=True, padx=8, pady=8)
        dashboard = ttk.Frame(tabs, padding=8)
        logs = ttk.Frame(tabs, padding=8)
        tools = ttk.Frame(tabs, padding=8)
        tabs.add(dashboard, text="État et services")
        tabs.add(logs, text="Logs")
        tabs.add(tools, text="Outils")
        ttk.Label(
            dashboard, textvariable=self.status, style="Status.TLabel",
            padding=(12, 10),
        ).pack(fill=X)
        actions = ttk.Frame(dashboard)
        actions.pack(fill=X, pady=8)
        for label in list(ACTIONS)[:5]:
            style = "Danger.TButton" if label == "Arrêter GG-Project" else (
                "Primary.TButton" if label.startswith("Démarrer") else
                "Secondary.TButton"
            )
            button = ttk.Button(
                actions, text=label, style=style,
                command=lambda name=label: self.run_action(name),
            )
            button.pack(side=LEFT, padx=3)
            self.action_buttons.append(button)
        ttk.Button(
            actions, text="Actualiser", style="Secondary.TButton",
            command=self.refresh,
        ).pack(
            side=LEFT, padx=3
        )
        ttk.Button(
            actions, text="Ouvrir tous les services web",
            style="Primary.TButton", command=self.open_all,
        ).pack(side=LEFT, padx=3)
        columns = ("service", "container", "state", "health", "internal",
                   "external", "protocol", "url")
        self.table = ttk.Treeview(
            dashboard, columns=columns, show="headings", height=14
        )
        titles = ("Service", "Conteneur", "État", "Santé", "Interne", "Hôte",
                  "Proto", "URL locale")
        widths = (100, 175, 80, 80, 65, 65, 55, 235)
        for column, title, width in zip(columns, titles, widths):
            self.table.heading(column, text=title)
            self.table.column(column, width=width)
        self.table.pack(fill=BOTH, expand=True)
        row = ttk.Frame(dashboard)
        row.pack(fill=X, pady=5)
        ttk.Button(row, text="Ouvrir la sélection",
                   command=self.open_selected).pack(side=LEFT, padx=3)
        ttk.Button(row, text="Copier l'adresse",
                   command=self.copy_selected).pack(side=LEFT, padx=3)
        self.output = ScrolledText(dashboard, height=9, wrap="word")
        self._style_text(self.output)
        self.output.pack(fill=BOTH, expand=True)

        controls = ttk.Frame(logs)
        controls.pack(fill=X)
        self.log_combo = ttk.Combobox(
            controls, textvariable=self.log_service, state="readonly", width=25
        )
        self.log_combo.pack(side=LEFT, padx=3)
        ttk.Label(controls, text="Lignes").pack(side=LEFT)
        ttk.Combobox(
            controls, textvariable=self.log_lines,
            values=("50", "100", "200", "500", "1000"),
            state="readonly", width=7,
        ).pack(side=LEFT, padx=3)
        for label, command in (
            ("Actualiser", self.refresh_logs), ("Suivre", self.start_follow),
            ("Arrêter le suivi", self.stop_follow), ("Copier", self.copy_logs),
        ):
            ttk.Button(controls, text=label, command=command).pack(
                side=LEFT, padx=3
            )
        self.logs_text = ScrolledText(logs, wrap="none")
        self._style_text(self.logs_text)
        self.logs_text.pack(fill=BOTH, expand=True, pady=8)
        descriptions = {
            "Diagnostic": "Vérifie Docker, Compose, ports et prérequis.",
            "Audit de sécurité": "Contrôle la configuration locale.",
            "Audit d'environnement": "Vérifie les variables requises.",
            "Environnement API": "Affiche les valeurs avec secrets masqués.",
        }
        for label in list(ACTIONS)[5:]:
            row = ttk.Frame(tools)
            row.pack(fill=X, pady=4)
            ttk.Label(row, text=label, width=24).pack(side=LEFT)
            ttk.Label(row, text=descriptions[label]).pack(
                side=LEFT, expand=True, fill=X
            )
            ttk.Button(
                row, text="Exécuter",
                command=lambda name=label: self.run_action(name),
            ).pack(side=LEFT)

    def _configure_brand_theme(self) -> None:
        style = ttk.Style(self.root)
        style.theme_use("clam")
        colors = {
            "bg": "#0f172a",
            "surface": "#111d2f",
            "surface_2": "#15253b",
            "text": "#e7eefc",
            "muted": "#9db0cf",
            "border": "#1f314b",
            "blue": "#5aa9f2",
            "green": "#48bbb4",
            "pink": "#f672a5",
            "danger": "#f87171",
        }
        self.colors = colors
        self.root.configure(background=colors["bg"])
        style.configure(".", background=colors["bg"], foreground=colors["text"],
                        font=("Segoe UI", 10))
        style.configure("TFrame", background=colors["bg"])
        style.configure("Header.TFrame", background=colors["surface"])
        style.configure("Header.TLabel", background=colors["surface"])
        style.configure(
            "Brand.TLabel", background=colors["surface"],
            foreground=colors["text"], font=("Segoe UI", 18, "bold"),
        )
        style.configure(
            "BrandSub.TLabel", background=colors["surface"],
            foreground=colors["green"], font=("Segoe UI", 8, "bold"),
        )
        style.configure(
            "Status.TLabel", background=colors["surface_2"],
            foreground=colors["muted"],
        )
        style.configure(
            "TNotebook", background=colors["bg"], borderwidth=0,
        )
        style.configure(
            "TNotebook.Tab", background=colors["surface"],
            foreground=colors["muted"], padding=(18, 9), borderwidth=0,
        )
        style.map(
            "TNotebook.Tab",
            background=[("selected", colors["surface_2"])],
            foreground=[("selected", colors["green"])],
        )
        style.configure(
            "TButton", background=colors["surface_2"],
            foreground=colors["text"], bordercolor=colors["border"],
            padding=(11, 8), relief="flat",
        )
        style.map("TButton", background=[("active", "#1a2c45")])
        style.configure(
            "Primary.TButton", background=colors["green"],
            foreground=colors["bg"], bordercolor=colors["green"],
            font=("Segoe UI", 9, "bold"),
        )
        style.map("Primary.TButton", background=[("active", colors["blue"])])
        style.configure(
            "Secondary.TButton", background=colors["surface_2"],
            foreground="#b9d3ff", bordercolor=colors["border"],
        )
        style.configure(
            "Danger.TButton", background=colors["surface_2"],
            foreground=colors["danger"], bordercolor=colors["danger"],
        )
        style.configure(
            "Treeview", background=colors["surface"],
            fieldbackground=colors["surface"], foreground=colors["text"],
            rowheight=30, bordercolor=colors["border"],
        )
        style.configure(
            "Treeview.Heading", background=colors["surface_2"],
            foreground=colors["muted"], relief="flat",
            font=("Segoe UI", 9, "bold"),
        )
        style.map(
            "Treeview",
            background=[("selected", "#306875")],
            foreground=[("selected", colors["text"])],
        )
        style.configure(
            "TCombobox", fieldbackground=colors["surface_2"],
            background=colors["surface_2"], foreground=colors["text"],
            arrowcolor=colors["green"], bordercolor=colors["border"],
        )
        style.configure(
            "TLabel", background=colors["bg"], foreground=colors["text"],
        )

    def _style_text(self, widget: ScrolledText) -> None:
        widget.configure(
            background=self.colors["surface"], foreground=self.colors["text"],
            insertbackground=self.colors["green"],
            selectbackground="#306875", relief="flat",
            highlightthickness=1, highlightbackground=self.colors["border"],
            font=("DejaVu Sans Mono", 9),
        )

    def _append(self, text: str) -> None:
        self.output.insert(END, text.rstrip() + "\n")
        self.output.see(END)

    def _set_busy(self, busy: bool) -> None:
        self.busy = busy
        for button in self.action_buttons:
            button.configure(state="disabled" if busy else "normal")

    def run_action(self, name: str) -> None:
        if self.busy:
            self._append("Une action est déjà en cours.")
            return
        if name == "Arrêter GG-Project" and not messagebox.askyesno(
            "Confirmation", "Arrêter les services GG-Project ?"
        ):
            return
        command = ACTIONS[name]
        self._set_busy(True)
        self._append(f"$ {' '.join(command)}")

        def worker() -> None:
            self.action_process = subprocess.Popen(
                command, cwd=self.repo, stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT, text=True, start_new_session=True,
            )
            output, _ = self.action_process.communicate()
            returncode = self.action_process.returncode
            self.action_process = None
            if name == "Environnement API":
                output = mask_secrets(output)
            self.events.put(("action", (returncode, output)))

        threading.Thread(target=worker, daemon=True).start()

    def refresh(self) -> None:
        def worker() -> None:
            result = ([], ["Docker n'est pas installé."])
            if docker_available():
                try:
                    result = discover_services(self.repo)
                except (FileNotFoundError, OSError) as error:
                    result = ([], [str(error)])
            self.events.put(("refresh", result))

        threading.Thread(target=worker, daemon=True).start()

    def _render_services(self, services, errors) -> None:
        self.services = services
        self.table.delete(*self.table.get_children())
        running = sum(service.state == "running" for service in services)
        failed = sum(
            service.state in {"exited", "dead"} or service.health == "unhealthy"
            for service in services
        )
        overall = ("arrêté" if not running else
                   "démarré" if running == len(services) else
                   "partiellement démarré")
        docker_state = "actif" if not errors else "indisponible ou arrêté"
        self.status.set(
            f"Docker : {docker_state} | GG-Project : {overall} | "
            f"{running} actif(s) | {failed} en erreur | "
            f"Actualisé le {datetime.now():%d/%m/%Y à %H:%M:%S}"
        )
        names = []
        for service in services:
            names.append(service.name)
            for port in service.ports or [None]:
                url = service_url(service, port) if port else None
                self.table.insert("", END, values=(
                    service.name, service.container, service.state,
                    service.health, port.internal if port else "—",
                    port.external if port and port.external else "—",
                    port.protocol if port else "—", url or "—",
                ))
        self.log_combo["values"] = names
        if names and self.log_service.get() not in names:
            self.log_service.set(names[0])
        for error in errors:
            self._append(f"Erreur : {error}")

    def selected_address(self):
        selected = self.table.selection()
        if not selected:
            return None
        values = self.table.item(selected[0], "values")
        return values[7] if values[7] != "—" else (
            f"localhost:{values[5]}" if values[5] != "—" else None
        )

    def open_selected(self) -> None:
        address = self.selected_address()
        if not address or not address.startswith(("http://", "https://")):
            messagebox.showinfo("Service", "Ce service n'a pas d'URL web.")
        elif not webbrowser.open(address):
            messagebox.showerror("Navigateur", f"Impossible d'ouvrir {address}")

    def copy_selected(self) -> None:
        address = self.selected_address()
        if address:
            self.root.clipboard_clear()
            self.root.clipboard_append(address)

    def open_all(self) -> None:
        urls = unique_urls(self.services)
        if not urls:
            self._append("Aucun service web exposé détecté.")
        for url in urls:
            try:
                urllib.request.urlopen(url, timeout=2).close()
            except Exception as error:
                self._append(f"Service inaccessible : {url} ({error})")
                continue
            if not webbrowser.open(url):
                self._append(f"Navigateur impossible à ouvrir pour {url}")

    def log_command(self, follow: bool) -> list[str]:
        return [*compose_base(self.repo), "--profile", "*", "logs",
                *(["-f"] if follow else []), "--no-color",
                f"--tail={self.log_lines.get()}", self.log_service.get()]

    def refresh_logs(self) -> None:
        if not self.log_service.get():
            return

        def worker() -> None:
            result = run_command(self.log_command(False), self.repo)
            self.events.put(("logs", (result.returncode,
                                      result.stdout + result.stderr)))

        threading.Thread(target=worker, daemon=True).start()

    def start_follow(self) -> None:
        if not self.log_service.get():
            return
        if self.follow_process and self.follow_process.poll() is None:
            return
        self.follow_process = subprocess.Popen(
            self.log_command(True), cwd=self.repo, stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT, text=True, start_new_session=True,
        )

        def reader() -> None:
            for line in self.follow_process.stdout:
                self.events.put(("log_line", line))
            self.events.put(("follow_stopped", None))

        threading.Thread(target=reader, daemon=True).start()

    def stop_follow(self) -> None:
        if self.follow_process:
            terminate_process(self.follow_process)
            self.follow_process = None

    def copy_logs(self) -> None:
        self.root.clipboard_clear()
        self.root.clipboard_append(self.logs_text.get("1.0", END))

    def _drain_events(self) -> None:
        try:
            while True:
                event, payload = self.events.get_nowait()
                if event == "refresh":
                    self._render_services(*payload)
                elif event == "action":
                    code, output = payload
                    self._append(output or f"Commande terminée (code {code}).")
                    self._set_busy(False)
                    self.refresh()
                elif event == "logs":
                    code, output = payload
                    self.logs_text.delete("1.0", END)
                    self.logs_text.insert(
                        END, output or f"Aucun log (code {code})."
                    )
                elif event == "log_line":
                    self.logs_text.insert(END, payload)
                    self.logs_text.see(END)
                elif event == "follow_stopped":
                    self.follow_process = None
        except queue.Empty:
            pass
        self.root.after(100, self._drain_events)

    def close(self) -> None:
        if self.action_process:
            terminate_process(self.action_process)
            self.action_process = None
        self.stop_follow()
        self.root.destroy()


def main() -> None:
    root = Tk()
    Launcher(root)
    root.mainloop()


if __name__ == "__main__":
    main()
