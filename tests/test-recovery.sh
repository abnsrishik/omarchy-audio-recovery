
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/omarchy-audio-recovery.sh"
TMP_DIR="$(mktemp -d)"

trap 'rm -rf "$TMP_DIR"' EXIT

MOCK_BIN="$TMP_DIR/mocks"
FIXTURE="$TMP_DIR/alsa-base.conf"
LOG="$TMP_DIR/mkinitcpio.log"

mkdir -p "$MOCK_BIN"

# Mock sudo: execute commands without elevated privileges.
cat > "$MOCK_BIN/sudo" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
"$@"
MOCK

# Mock mkinitcpio: record calls without rebuilding the real initramfs.
cat > "$MOCK_BIN/mkinitcpio" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$TEST_LOG"
MOCK

chmod +x "$MOCK_BIN/sudo" "$MOCK_BIN/mkinitcpio"

export PATH="$MOCK_BIN:$PATH"
export TEST_LOG="$LOG"
export OMARCHY_AUDIO_RECOVERY_CONFIG="$FIXTURE"

# Prepare an isolated test configuration.
cat > "$FIXTURE" <<'CONFIG'
# Test configuration
options snd-intel-dspcfg dsp_driver=1
CONFIG

echo "[TEST 1] Dry run"

OUTPUT="$(bash "$SCRIPT")"

grep -Fq "Dry run" <<< "$OUTPUT"
grep -Fxq "options snd-intel-dspcfg dsp_driver=1" "$FIXTURE"

echo "[PASS] Dry run made no changes."

echo "[TEST 2] Apply"

OUTPUT="$(bash "$SCRIPT" --apply)"

grep -Fq "AUDIO CONFIGURATION CHANGE APPLIED" <<< "$OUTPUT"
grep -Fxq "# options snd-intel-dspcfg dsp_driver=1" "$FIXTURE"

BACKUP="$(find "$TMP_DIR" -maxdepth 1 -name 'alsa-base.conf.backup.*' -print -quit)"

[[ -n "$BACKUP" ]]
grep -Fxq "options snd-intel-dspcfg dsp_driver=1" "$BACKUP"

echo "[PASS] Apply and backup creation."

echo "[TEST 3] Rollback"

bash "$SCRIPT" --rollback "$BACKUP"

grep -Fxq "options snd-intel-dspcfg dsp_driver=1" "$FIXTURE"

echo "[PASS] Rollback restored the original configuration."

echo "[TEST 4] Initramfs command"

[[ "$(wc -l < "$LOG")" -eq 2 ]]
grep -Fxq -- "-P" "$LOG"

echo "[PASS] Both operations invoked mocked mkinitcpio -P."

echo
echo "All recovery tests passed."

