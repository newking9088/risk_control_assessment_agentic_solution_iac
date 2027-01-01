# /// script
# requires-python = ">=3.10"
# ///
"""Run the checks that CI runs: uv run scripts/check.py

Needs Docker, and no Azure account. The tool versions are in .github/scanners/Dockerfile.
"""

import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TERRAFORM = """
export TF_IN_AUTOMATION=1 TF_PLUGIN_CACHE_DIR=/tmp/plugins TF_INPUT=0
mkdir -p "$TF_PLUGIN_CACHE_DIR"
terraform fmt -check -recursive infrastructure
for dir in modules/platform dev qa stage prod; do
  export TF_DATA_DIR="/tmp/data/$dir"
  terraform -chdir="infrastructure/$dir" init -backend=false -lockfile=readonly >/dev/null
  echo "$dir: $(terraform -chdir="infrastructure/$dir" validate -no-color | head -n 1)"
done
export TF_DATA_DIR=/tmp/data/modules/platform
terraform -chdir=infrastructure/modules/platform test -no-color
"""


def image(name):
    """Find the pinned image of a tool."""
    pins = (ROOT / ".github/scanners/Dockerfile").read_text(encoding="utf-8")
    return re.search(rf"^FROM (\S+) AS {name}$", pins, re.MULTILINE)[1]


def container(name, *command, shell=False):
    start = ["docker", "run", "--rm", "-v", f"{ROOT}:/repo", "-w", "/repo"]
    if shell:
        return [*start, "--entrypoint", "sh", image(name), "-euc", *command]
    return [*start, image(name), *command]


CHECKS = {
    "Examples hold only placeholders": [sys.executable, "scripts/check_examples.py"],
    "Terraform format, validation, and tests": container("terraform", TERRAFORM, shell=True),
    "Lint": container(
        "tflint",
        "tflint --init >/dev/null && tflint --recursive --config /repo/.tflint.hcl && echo Clean",
        shell=True,
    ),
    "High and critical configuration problems": container(
        "trivy", "config", "--quiet", "--exit-code", "1", "--severity", "HIGH,CRITICAL",
        "infrastructure",
    ),
}


def run(command):
    start = time.monotonic()
    done = subprocess.run(
        command, cwd=ROOT, text=True, encoding="utf-8", errors="replace",
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
    )
    return done.returncode, done.stdout.strip(), time.monotonic() - start


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    if subprocess.run(["docker", "info"], capture_output=True).returncode:
        sys.exit("Docker is not running. Start it, then try again.")
    failed = []
    with ThreadPoolExecutor() as pool:
        for name, (code, output, seconds) in zip(CHECKS, pool.map(run, CHECKS.values())):
            print(f"== {name}: {'FAILED' if code else 'passed'} in {seconds:.0f} s\n{output}\n", flush=True)
            if code:
                failed.append(name)
    print(f"Failed: {', '.join(failed)}" if failed else "All checks passed.")
    sys.exit(bool(failed))


if __name__ == "__main__":
    main()
