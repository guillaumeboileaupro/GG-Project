"""Write a synthetic .env for the compose smoke test from GG-Infra/.env.demo.example.

Every CHANGE_ME value gets a fresh random secret; public URLs point to
demo.localhost. Nothing here is a real credential, and the file is created
with owner-only permissions.
"""
import os
import secrets
import sys

OVERRIDES = {
    "DOMAIN_BASE": "demo.localhost",
    "ACME_EMAIL": "smoke@gg-project.invalid",
    "FRONTEND_BASE_URL": "https://demo.localhost",
    "API_BASE_URL": "https://api.demo.localhost",
    "APP_ORIGIN": "https://demo.localhost",
    "CORS_ORIGIN": "https://demo.localhost",
    "CORS_ALLOWED_ORIGINS": "https://demo.localhost,https://api.demo.localhost",
}


def render(lines):
    for line in lines:
        key, sep, value = line.rstrip("\n").partition("=")
        if line.startswith("#") or not sep:
            yield line
        elif key in OVERRIDES:
            yield f"{key}={OVERRIDES[key]}\n"
        elif "CHANGE_ME" in value:
            yield f"{key}={secrets.token_hex(32)}\n"
        else:
            yield line


def main(source, target):
    with open(source, encoding="utf-8") as handle:
        content = list(render(handle))
    fd = os.open(target, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as handle:
        handle.writelines(content)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
