"""Deployment contract tests: port registry, compose, units, model manifest.

Run with: python -m unittest discover -s tests -v
No network, no docker, no host state needed; PyYAML required for the YAML checks.
"""

from __future__ import annotations

import json
import re
import typing
import unittest
from pathlib import Path

yaml: typing.Any
try:
    import yaml  # noqa: F811
except ImportError:  # pragma: no cover - CI installs pyyaml
    yaml = None

ROOT = Path(__file__).resolve().parents[1]
REGISTRY = ROOT / "config" / "ports.yaml"
COMPOSE = ROOT / "compose.yaml"
MANIFEST = ROOT / "models" / "manifest.json"
UNITS = ["abrasax-backend.service", "abrasax-agents.service"]
SHA256 = re.compile(r"^[0-9a-f]{64}$")


def load_yaml(path: Path):
    with path.open(encoding="utf-8") as fh:
        return yaml.safe_load(fh)


@unittest.skipUnless(yaml, "PyYAML not installed")
class RegistryTests(unittest.TestCase):
    def setUp(self):
        self.registry = load_yaml(REGISTRY)

    def test_is_flat_name_port_map(self):
        self.assertIsInstance(self.registry, dict)
        self.assertGreaterEqual(len(self.registry), 10)
        for name, port in self.registry.items():
            self.assertRegex(name, r"^[a-z0-9][a-z0-9-]*$")
            self.assertIsInstance(port, int, f"{name} is not an int port")

    def test_ports_unique_and_in_range(self):
        ports = list(self.registry.values())
        self.assertEqual(len(ports), len(set(ports)), "duplicate ports in registry")
        for name, port in self.registry.items():
            self.assertTrue(1 <= port <= 65535, f"{name}={port} out of range")

    def test_known_core_ports_present(self):
        expected = {
            "lmstudio": 1234,
            "abrasax-brain": 9626,
            "abrasax-gateway": 9001,
            "ts-agent-core": 4200,
            "grafana": 3100,
            "prometheus": 9090,
        }
        for name, port in expected.items():
            self.assertEqual(self.registry.get(name), port, f"{name} moved or missing")

    def test_published_compose_ports_are_registered(self):
        compose = load_yaml(COMPOSE)
        registered = set(self.registry.values())
        for name, svc in compose["services"].items():
            for spec in svc.get("ports", []):
                host_port = int(str(spec).rsplit(":", 1)[-1].split("/")[0])
                self.assertIn(host_port, registered, f"{name} publishes unregistered port {host_port}")


@unittest.skipUnless(yaml, "PyYAML not installed")
class ComposeTests(unittest.TestCase):
    def setUp(self):
        self.compose = load_yaml(COMPOSE)
        self.services = self.compose["services"]

    def test_expected_services_present(self):
        for name in ("abrasax-backend", "abrasax-agents", "prometheus", "grafana"):
            self.assertIn(name, self.services)

    def test_released_images_only(self):
        for name, svc in self.services.items():
            self.assertNotIn("build", svc, f"{name} uses build: — images must be released tags")
            image = svc.get("image", "")
            self.assertTrue(image, f"{name} has no image")
            self.assertIn(":", image, f"{name} image is not tagged")
            self.assertNotIn(":latest", image, f"{name} uses a floating :latest tag")

    def test_tag_override_uses_abrasax_tag(self):
        for name in ("abrasax-backend", "abrasax-agents"):
            image = self.services[name]["image"]
            self.assertIn("${ABRASAX_TAG:-", image, f"{name} does not pin via ABRASAX_TAG")

    def test_bindings_are_loopback(self):
        for name, svc in self.services.items():
            for spec in svc.get("ports", []):
                self.assertTrue(str(spec).startswith("127.0.0.1:"), f"{name} port {spec} is not loopback-bound")

    def test_secrets_come_from_environment(self):
        gf = self.services["grafana"]["environment"]
        backend = self.services["abrasax-backend"]["environment"]
        self.assertRegex(str(gf["GF_SECURITY_ADMIN_PASSWORD"]), r"^\$\{GRAFANA_ADMIN_PASSWORD")
        self.assertRegex(str(backend["ABRASAX_GATEWAY_TOKEN"]), r"^\$\{ABRASAX_GATEWAY_TOKEN")
        self.assertEqual(str(gf.get("GF_AUTH_ANONYMOUS_ENABLED")), "false")

    def test_every_service_has_healthcheck(self):
        for name, svc in self.services.items():
            self.assertIn("healthcheck", svc, f"{name} has no healthcheck")


class ManifestTests(unittest.TestCase):
    def setUp(self):
        with MANIFEST.open(encoding="utf-8") as fh:
            self.manifest = json.load(fh)

    def test_schema_and_nonempty(self):
        self.assertEqual(self.manifest["schema"], "abrasax.models.manifest/1")
        self.assertEqual(self.manifest["algorithm"], "sha256")
        self.assertGreaterEqual(len(self.manifest["models"]), 1)

    def test_entries_are_names_and_digests_only(self):
        for entry in self.manifest["models"]:
            self.assertIn("name", entry)
            self.assertRegex(entry["sha256"], SHA256, f"{entry['name']} sha256 malformed")
            self.assertIsInstance(entry["bytes"], int)
            self.assertGreater(entry["bytes"], 0)
            self.assertFalse((ROOT / entry["file"]).exists(), f"{entry['file']} must not be tracked")

    def test_no_weights_tracked(self):
        allowed = {".gguf"}
        found = [p for p in ROOT.rglob("*") if p.suffix.lower() in allowed]
        self.assertEqual(found, [], f"weight files tracked: {found}")


class UnitTests(unittest.TestCase):
    def test_units_exist_and_are_hardened(self):
        for unit in UNITS:
            text = (ROOT / "systemd" / unit).read_text(encoding="utf-8")
            for section in ("[Unit]", "[Service]", "[Install]"):
                self.assertIn(section, text, f"{unit} missing {section}")
            for needle in ("User=abrasax", "NoNewPrivileges=true", "ProtectSystem=strict", "ExecStart=", "Restart="):
                self.assertIn(needle, text, f"{unit} missing {needle}")


class HygieneTests(unittest.TestCase):
    def test_ignore_rules_block_secrets(self):
        text = (ROOT / ".gitignore").read_text(encoding="utf-8")
        for pattern in (".env", "*.key", "**/secrets/**", "*.gguf"):
            self.assertIn(pattern, text, f".gitignore does not block {pattern}")

    def test_no_file_over_50mb(self):
        big = [str(p.relative_to(ROOT)) for p in ROOT.rglob("*") if p.is_file() and p.stat().st_size > 50 * 1024 * 1024]
        self.assertEqual(big, [], f"files over 50 MB: {big}")


if __name__ == "__main__":
    unittest.main()
