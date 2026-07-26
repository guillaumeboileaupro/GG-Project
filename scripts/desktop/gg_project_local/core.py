"""Testable Docker discovery, process, URL, and security helpers."""

from __future__ import annotations

import json
import os
import re
import shutil
import signal
import subprocess
from dataclasses import dataclass, field
from pathlib import Path
from typing import Iterable, Sequence

NON_HTTP_SERVICES = {"mongo", "mongodb", "redis", "docker-proxy"}
SENSITIVE_PATTERN = re.compile(
    r"(secret|password|passwd|token|api[_-]?key|private[_-]?key|credential)",
    re.IGNORECASE,
)


@dataclass
class Port:
    internal: int
    external: int | None
    protocol: str = "tcp"
    host_ip: str = ""


@dataclass
class Service:
    name: str
    container: str = ""
    state: str = "absent"
    health: str = "—"
    ports: list[Port] = field(default_factory=list)


@dataclass
class CommandResult:
    command: tuple[str, ...]
    returncode: int
    stdout: str
    stderr: str


def resolve_repo_root(start: Path | None = None) -> Path:
    candidate = (start or Path(__file__)).resolve()
    for parent in (candidate, *candidate.parents):
        if (parent / "Makefile").is_file() and (parent / "GG-Infra").is_dir():
            return parent
    raise FileNotFoundError("Dépôt GG-Project introuvable (Makefile/GG-Infra absents).")


def env_file(repo: Path) -> Path:
    local = repo / "GG-Infra/.env.local"
    return local if local.is_file() else repo / "GG-Infra/.env"


def compose_file(repo: Path) -> Path:
    for relative in ("GG-Infra/docker-compose.local.yml",
                     "GG-Infra/docker-compose.yml", "docker-compose.yml"):
        candidate = repo / relative
        if candidate.is_file():
            return candidate
    raise FileNotFoundError("Aucun fichier Docker Compose local trouvé.")


def compose_base(repo: Path) -> list[str]:
    return ["docker", "compose", "--env-file", str(env_file(repo)),
            "-f", str(compose_file(repo))]


def run_command(command: Sequence[str], cwd: Path,
                timeout: int | None = None) -> CommandResult:
    completed = subprocess.run(
        list(command), cwd=cwd, capture_output=True, text=True,
        timeout=timeout, check=False,
    )
    return CommandResult(tuple(command), completed.returncode,
                         completed.stdout, completed.stderr)


def mask_secrets(text: str) -> str:
    masked = []
    for line in text.splitlines():
        match = re.match(r"^(\s*([^:=\s]+)\s*[:=]\s*)(.*)$", line)
        if match and SENSITIVE_PATTERN.search(match.group(2)):
            masked.append(f"{match.group(1)}[MASQUÉ]")
        else:
            masked.append(line)
    return "\n".join(masked)


def parse_compose_ps(payload: str) -> list[Service]:
    services = []
    for raw_line in payload.splitlines():
        try:
            item = json.loads(raw_line)
        except (json.JSONDecodeError, TypeError):
            continue
        ports = [
            Port(int(port["TargetPort"]),
                 int(port["PublishedPort"]) if port.get("PublishedPort") else None,
                 port.get("Protocol", "tcp"), port.get("URL", ""))
            for port in item.get("Publishers") or [] if port.get("TargetPort")
        ]
        services.append(Service(
            item.get("Service") or item.get("Name", ""),
            item.get("Name", ""), item.get("State", "unknown"),
            item.get("Health") or "—", ports,
        ))
    return services


def discover_services(repo: Path) -> tuple[list[Service], list[str]]:
    errors = []
    config = run_command(
        [*compose_base(repo), "--profile", "*", "config", "--services"], repo
    )
    names = config.stdout.split() if config.returncode == 0 else []
    if config.returncode:
        errors.append(config.stderr.strip() or "Lecture Docker Compose impossible.")
    status = run_command([*compose_base(repo), "--profile", "*", "ps", "--all",
                          "--format", "json"], repo)
    runtime = parse_compose_ps(status.stdout) if status.returncode == 0 else []
    if status.returncode:
        errors.append(status.stderr.strip() or "État Docker indisponible.")
    by_name = {service.name: service for service in runtime}
    ordered = dict.fromkeys([*names, *(service.name for service in runtime)])
    return [by_name.get(name, Service(name)) for name in ordered], errors


def is_http(service: Service, port: Port) -> bool:
    if any(name in service.name.lower() for name in NON_HTTP_SERVICES):
        return False
    return port.external is not None and port.protocol.lower() == "tcp"


def service_url(service: Service, port: Port) -> str | None:
    if port.external is None or not is_http(service, port):
        return None
    scheme = "https" if 443 in {port.internal, port.external} else "http"
    return f"{scheme}://localhost:{port.external}"


def unique_urls(services: Iterable[Service]) -> list[str]:
    return list(dict.fromkeys(
        url for service in services for port in service.ports
        if (url := service_url(service, port))
    ))


def terminate_process(process: subprocess.Popen[str], timeout: float = 3) -> None:
    if process.poll() is not None:
        return
    try:
        os.killpg(process.pid, signal.SIGTERM)
        process.wait(timeout=timeout)
    except (ProcessLookupError, subprocess.TimeoutExpired):
        if process.poll() is None:
            os.killpg(process.pid, signal.SIGKILL)
            process.wait(timeout=timeout)


def desktop_entry(repo: Path, icon_path: Path) -> str:
    return "\n".join([
        "[Desktop Entry]", "Version=1.0", "Type=Application",
        "Name=GG-Project Local",
        "Comment=Gérer les services locaux de GG-Project",
        f"Exec={repo / 'scripts/desktop/gg-project-local'}",
        f"Icon={icon_path}", "Terminal=false",
        "Categories=Development;", "StartupNotify=true", "",
    ])


def docker_available() -> bool:
    return shutil.which("docker") is not None
