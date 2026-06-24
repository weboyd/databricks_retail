from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

PROMPT = "Show me the latest vape pricing trend in the UK"


def _configure_ca_bundle() -> None:
    if all(
        os.environ.get(name)
        for name in ("SSL_CERT_FILE", "REQUESTS_CA_BUNDLE", "CURL_CA_BUNDLE", "AZURE_CA_BUNDLE")
    ):
        return

    try:
        import certifi
    except Exception:  # noqa: BLE001
        certifi = None

    ca_bundle = certifi.where() if certifi else r"C:\Windows\System32\curl-ca-bundle.crt"
    if not Path(ca_bundle).exists():
        return
    os.environ.setdefault("SSL_CERT_FILE", ca_bundle)
    os.environ.setdefault("REQUESTS_CA_BUNDLE", ca_bundle)
    os.environ.setdefault("CURL_CA_BUNDLE", ca_bundle)
    os.environ.setdefault("AZURE_CA_BUNDLE", ca_bundle)


def main() -> int:
    prompt = " ".join(sys.argv[1:]).strip() or PROMPT
    repo_root = Path(__file__).resolve().parents[1]
    _configure_ca_bundle()

    try:
        check = subprocess.run(
            ["azd", "ai", "agent", "show"],
            cwd=repo_root,
            text=True,
            capture_output=True,
            encoding="utf-8",
            errors="replace",
            check=False,
        )
    except FileNotFoundError:
        print("azd is not installed or not on PATH.")
        return 1

    if check.returncode != 0:
        sys.stdout.write(check.stdout)
        sys.stderr.write(check.stderr)
        print("Hosted agent is not available yet. Run azd up after authenticating with az and azd.")
        return check.returncode

    result = subprocess.run(
        ["azd", "ai", "agent", "invoke", prompt],
        cwd=repo_root,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
