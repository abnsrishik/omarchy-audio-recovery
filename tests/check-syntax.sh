#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)/omarchy-audio-recovery.sh"
bash -n "$SCRIPT"
"$SCRIPT" --version | grep -Fx '0.1.0' >/dev/null
"$SCRIPT" --help | grep -F -- '--apply' >/dev/null
printf 'Basic syntax and CLI smoke checks passed.\n'
