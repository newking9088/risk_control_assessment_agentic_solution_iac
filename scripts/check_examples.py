"""Fail if an example holds a real-looking address or ID, or if the environments differ."""

import ipaddress
import re
import subprocess
import sys
from pathlib import Path

DOCUMENTATION = ipaddress.ip_network("203.0.113.0/24")  # RFC 5737
ADDRESS = re.compile(r"(?<![\d.])\d{1,3}(?:\.\d{1,3}){3}(?![\d.])")
UUID = re.compile(r"\b[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\b", re.IGNORECASE)
PLACEHOLDER = re.compile(r"00000000-0000-0000-0000-0{10}\d{2}")
ENVIRONMENTS = ("dev", "qa", "stage", "prod")
SHARED = ("main.tf", "variables.tf", ".terraform.lock.hcl")


def problems_in(text: str) -> list[str]:
    found = []
    for value in ADDRESS.findall(text):
        try:
            address = ipaddress.ip_address(value)
        except ValueError:
            continue  # A version number, not an address.
        if address.is_global or (not address.is_private and address not in DOCUMENTATION):
            found.append(f"public address {value}: use {DOCUMENTATION}")
    found += [f"ID {value}: use a placeholder" for value in UUID.findall(text) if not PLACEHOLDER.fullmatch(value)]
    return found


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    failures = []
    for name in subprocess.check_output(["git", "ls-files"], cwd=root, text=True).splitlines():
        path = root / name
        if path.is_file():
            failures += [f"{name}: {p}" for p in problems_in(path.read_text(encoding="utf-8", errors="ignore"))]
    for name in SHARED:
        copies = {(root / "infrastructure" / e / name).read_bytes() for e in ENVIRONMENTS}
        if len(copies) != 1:
            failures.append(f"{name} differs between environments")
    print("\n".join(failures) or "Examples use placeholders, and the environments match.")
    return bool(failures)


if __name__ == "__main__":
    sys.exit(main())
