import json
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from scripts.desktop.gg_project_local.core import (
    Port, Service, desktop_entry, is_http, mask_secrets, parse_compose_ps,
    resolve_repo_root, run_command, service_url, terminate_process, unique_urls,
)


class LauncherCoreTests(unittest.TestCase):
    def test_parse_services_and_ports(self):
        payload = json.dumps({
            "Service": "api", "Name": "gg-project_api", "State": "running",
            "Health": "healthy", "Publishers": [{
                "TargetPort": 3000, "PublishedPort": 6000,
                "Protocol": "tcp", "URL": "127.0.0.1",
            }],
        })
        service = parse_compose_ps(payload)[0]
        self.assertEqual(service.name, "api")
        self.assertEqual(service.ports[0].external, 6000)
        self.assertEqual(service.health, "healthy")

    def test_urls_distinguish_http_and_deduplicate(self):
        api = Service("api", ports=[Port(3000, 6000), Port(3000, 6000)])
        mongo = Service("mongo", ports=[Port(27017, 27021)])
        self.assertTrue(is_http(api, api.ports[0]))
        self.assertFalse(is_http(mongo, mongo.ports[0]))
        self.assertEqual(service_url(api, api.ports[0]), "http://localhost:6000")
        self.assertIsNone(service_url(mongo, mongo.ports[0]))
        self.assertEqual(unique_urls([api, mongo]), ["http://localhost:6000"])

    def test_masks_secrets(self):
        masked = mask_secrets(
            "PORT=3000\nJWT_SECRET=abc\napi-key: xyz\nNORMAL: visible"
        )
        self.assertIn("PORT=3000", masked)
        self.assertNotIn("abc", masked)
        self.assertNotIn("xyz", masked)
        self.assertIn("NORMAL: visible", masked)

    def test_command_return_code(self):
        result = run_command(["sh", "-c", "exit 7"], Path.cwd())
        self.assertEqual(result.returncode, 7)

    def test_resolves_repo_root(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "Makefile").touch()
            (root / "GG-Infra").mkdir()
            nested = root / "a/b"
            nested.mkdir(parents=True)
            self.assertEqual(resolve_repo_root(nested), root)

    def test_desktop_entry_is_absolute_and_graphical(self):
        entry = desktop_entry(Path("/opt/GG-Project"), Path("/home/me/icon.png"))
        self.assertIn(
            "Exec=/opt/GG-Project/scripts/desktop/gg-project-local", entry
        )
        self.assertIn("Terminal=false", entry)

    def test_installer_generates_desktop_file(self):
        repo = resolve_repo_root(Path(__file__))
        with tempfile.TemporaryDirectory() as directory:
            environment = dict(__import__("os").environ, XDG_DATA_HOME=directory)
            completed = subprocess.run(
                ["bash", "scripts/desktop/install_linux_launcher.sh"],
                cwd=repo, env=environment, capture_output=True, text=True,
                check=False,
            )
            self.assertEqual(completed.returncode, 0, completed.stderr)
            desktop = (
                Path(directory) / "applications/gg-project-local.desktop"
            ).read_text()
            self.assertIn(f"Exec={repo}/scripts/desktop/gg-project-local", desktop)
            self.assertIn("Terminal=false", desktop)
            self.assertTrue(
                (Path(directory) / "icons/gg-project-local.png").is_file()
            )
            icon = Path(directory) / "icons/gg-project-local.png"
            self.assertEqual(
                icon.read_bytes(),
                (repo / "scripts/desktop/gg-project-local.png").read_bytes(),
            )

    def test_follow_process_is_stopped(self):
        process = subprocess.Popen(
            ["sh", "-c", "sleep 30"], start_new_session=True, text=True
        )
        terminate_process(process)
        self.assertIsNotNone(process.poll())

    @mock.patch("scripts.desktop.gg_project_local.core.subprocess.run")
    def test_failed_command_is_reported(self, run):
        run.return_value = subprocess.CompletedProcess(
            ["make", "doctor"], 2, "out", "failure"
        )
        result = run_command(["make", "doctor"], Path.cwd())
        self.assertEqual(result.returncode, 2)
        self.assertEqual(result.stderr, "failure")


if __name__ == "__main__":
    unittest.main()
