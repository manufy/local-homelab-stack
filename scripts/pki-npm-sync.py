#!/usr/bin/env python3
"""Renew OpenBao's wildcard certificate and upload it to Nginx Proxy Manager.

Usage:
    pki-npm-sync.py [--force]

By default it only acts when the current certificate has fewer than 30 days
left. --force issues and uploads a new one anyway (for testing).

Reads:
    ~/.secrets/pki/issue-token   OpenBao token with the pki-issue policy
    ~/dev/stacks/ops/.env        DOMAIN, NPM_ADMIN_EMAIL, NPM_ADMIN_PASSWORD
                                 and, optionally, NPM_CERT_NAME
Writes:
    ~/.secrets/pki/wildcard.{crt,key}
    ~/Library/Logs/pki-renew.log

Limits: assumes OpenBao on 127.0.0.1:8200 and NPM on 127.0.0.1:81, and that the
proxy container is named "npmplus". It only touches the certificate whose
nice_name matches NPM_CERT_NAME (default "Wildcard example (OpenBao)").
"""

import json
import subprocess
import sys
import time
import urllib.error
import urllib.request
import uuid
from datetime import datetime, timezone
from pathlib import Path

HOME = Path.home()
SECRETS = HOME / ".secrets/pki"
OPS_ENV = HOME / "dev/stacks/ops/.env"
CA_PEM = HOME / "dev/stacks/pki/ca-site/CA.pem"
LOG = HOME / "Library/Logs/pki-renew.log"
BAO = "http://127.0.0.1:8200"
NPM = "http://127.0.0.1:81/api"
NPM_CONTAINER = "npmplus"
DEFAULT_CERT_NAME = "Wildcard example (OpenBao)"
DAYS_LEFT = 30


def log(msg: str) -> None:
    stamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    LOG.parent.mkdir(parents=True, exist_ok=True)
    with LOG.open("a") as fh:
        fh.write(f"{stamp} {msg}\n")


def read_env() -> dict[str, str]:
    env = {}
    for line in OPS_ENV.read_text().splitlines():
        if "=" in line and not line.startswith("#"):
            key, value = line.split("=", 1)
            env[key] = value
    return env


def http(url: str, data: dict | None = None, token: str | None = None,
         method: str = "POST") -> dict:
    body = json.dumps(data).encode() if data is not None else None
    req = urllib.request.Request(url, data=body, method=method)
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("X-Vault-Token", token)
    with urllib.request.urlopen(req, timeout=30) as res:
        raw = res.read()
    return json.loads(raw or b"{}")


def npm_auth(env: dict[str, str]) -> str:
    res = http(
        f"{NPM}/tokens",
        {"identity": env["NPM_ADMIN_EMAIL"], "secret": env["NPM_ADMIN_PASSWORD"]},
    )
    return res["token"]


def npm_call(path: str, token: str, data: dict | None = None,
             method: str = "GET") -> dict:
    req = urllib.request.Request(
        f"{NPM}{path}",
        data=json.dumps(data).encode() if data is not None else None,
        method=method,
    )
    req.add_header("Content-Type", "application/json")
    req.add_header("Authorization", f"Bearer {token}")
    with urllib.request.urlopen(req, timeout=60) as res:
        return json.loads(res.read() or b"{}")


def upload(cert_id: int, crt: str, key: str, token: str) -> None:
    boundary = uuid.uuid4().hex
    parts = []
    for name, content in (("certificate", crt), ("certificate_key", key)):
        parts.append(f"--{boundary}\r\n")
        parts.append(
            f'Content-Disposition: form-data; name="{name}"; '
            f'filename="{name}.pem"\r\n')
        parts.append("Content-Type: application/x-pem-file\r\n\r\n")
        parts.append(content)
        parts.append("\r\n")
    parts.append(f"--{boundary}--\r\n")
    body = "".join(parts).encode()
    req = urllib.request.Request(
        f"{NPM}/nginx/certificates/{cert_id}/upload", data=body, method="POST")
    req.add_header("Content-Type", f"multipart/form-data; boundary={boundary}")
    req.add_header("Authorization", f"Bearer {token}")
    with urllib.request.urlopen(req, timeout=120) as res:
        if res.status not in (200, 201):
            raise RuntimeError(f"upload HTTP {res.status}")


def days_left() -> int:
    crt = SECRETS / "wildcard.crt"
    if not crt.exists():
        return -1
    out = subprocess.run(
        ["openssl", "x509", "-in", str(crt), "-noout", "-enddate"],
        capture_output=True, text=True, check=True,
    ).stdout.strip()
    end = datetime.strptime(
        out.split("=", 1)[1].strip(), "%b %d %H:%M:%S %Y %Z"
    ).replace(tzinfo=timezone.utc)
    return int((end - datetime.now(timezone.utc)).days)


def main() -> int:
    force = "--force" in sys.argv[1:]
    left = days_left()
    if left > DAYS_LEFT and not force:
        print(f"{left} days left; nothing to do")
        return 0

    env = read_env()
    domain = env.get("DOMAIN", "").strip()
    if not domain or domain == "example.test":
        raise RuntimeError("set DOMAIN in stacks/ops/.env first")
    cert_name = env.get("NPM_CERT_NAME", DEFAULT_CERT_NAME)

    bao_token = (SECRETS / "issue-token").read_text().strip()
    data = http(
        f"{BAO}/v1/pki/issue/server",
        {"common_name": f"*.{domain}", "alt_names": domain, "ttl": "8760h"},
        token=bao_token,
    )["data"]
    (SECRETS / "wildcard.crt").write_text(data["certificate"])
    (SECRETS / "wildcard.key").write_text(data["private_key"])
    (SECRETS / "wildcard-chain.pem").write_text(data["issuing_ca"])
    for name in ("wildcard.crt", "wildcard.key", "wildcard-chain.pem"):
        (SECRETS / name).chmod(0o600)

    token = npm_auth(env)
    certs = npm_call("/nginx/certificates", token)
    match = [c for c in certs if c.get("nice_name") == cert_name]
    if not match:
        raise RuntimeError(
            f'no certificate named "{cert_name}" in NPM '
            f"(create it, or set NPM_CERT_NAME)")
    cert_id = match[0]["id"]
    upload(cert_id, data["certificate"], data["private_key"], token)
    subprocess.run(
        ["docker", "exec", NPM_CONTAINER, "nginx", "-s", "reload"], check=True)
    time.sleep(2)
    probe = subprocess.run(
        ["curl", "-s", "-o", "/dev/null", "-w", "%{http_code}",
         "--cacert", str(CA_PEM), "--max-time", "8", f"https://ca.{domain}/"],
        capture_output=True, text=True,
    ).stdout
    log(f"certificate renewed (id {cert_id}), https probe: {probe}")
    print(f"renewed; https probe: {probe}")
    return 0 if probe == "200" else 1


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (urllib.error.URLError, RuntimeError,
            subprocess.CalledProcessError) as exc:
        log(f"error: {exc}")
        print(f"error: {exc}", file=sys.stderr)
        raise SystemExit(1)
