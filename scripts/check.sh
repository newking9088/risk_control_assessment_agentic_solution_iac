#!/usr/bin/env bash
# Runs the checks that CI runs. Needs Docker and Python, and no Azure account.
set -euo pipefail
cd "$(dirname "$0")/.."

image() { awk -v name="$1" '$1 == "FROM" && $4 == name {print $2}' .github/scanners/Dockerfile; }
run() { docker run --rm -v "$PWD:/repo" -w /repo "$@"; }

python3 scripts/check_examples.py

run --entrypoint sh "$(image terraform)" -euc '
  export TF_IN_AUTOMATION=1 TF_PLUGIN_CACHE_DIR=/tmp/plugins TF_INPUT=0
  mkdir -p "$TF_PLUGIN_CACHE_DIR"
  terraform fmt -check -recursive infrastructure
  for dir in modules/platform dev qa stage prod; do
    echo "== $dir"
    export TF_DATA_DIR="/tmp/data/$dir"
    terraform -chdir="infrastructure/$dir" init -backend=false -lockfile=readonly >/dev/null
    terraform -chdir="infrastructure/$dir" validate
  done
  export TF_DATA_DIR=/tmp/data/modules/platform
  terraform -chdir=infrastructure/modules/platform test
'

run --entrypoint sh "$(image tflint)" -euc 'tflint --init && tflint --recursive --config /repo/.tflint.hcl'

run "$(image trivy)" config --quiet --exit-code 1 --severity HIGH,CRITICAL infrastructure
