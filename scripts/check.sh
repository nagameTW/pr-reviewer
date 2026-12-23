#!/usr/bin/env bash
# Runs every check. CI and contributors run this same script.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v python3 >/dev/null; then
  echo "check: install python3 first. scripts/check_docs.py needs 3.9 or later" >&2
  exit 1
fi

# "$BASH" and not `bash`: on macOS the suite must run with the system's 3.2.
"$BASH" tests/run-all.sh
python3 scripts/check_docs.py
echo "check: all passed"
