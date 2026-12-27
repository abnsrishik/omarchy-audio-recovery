#!/usr/bin/env bash
# Omarchy Audio Recovery - v0.1.0
# Applies a narrowly scoped Intel SOF/ALSA configuration workaround.
set -Eeuo pipefail

VERSION="0.1.0"
CONFIG="${OMARCHY_AUDIO_RECOVERY_CONFIG:-/etc/modprobe.d/alsa-base.conf}"
BACKUP=""
APPLY=0
ROLLBACK=""

info()    { printf '\n\033[1;34m[INFO]\033[0m %s\n' "$*"; }
success() { printf '\033[1;32m[OK]\033[0m %s\n' "$*"; }
warn()    { printf '\033[1;33m[WARN]\033[0m %s\n' "$*" >&2; }
error()   { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; }

usage() {
    cat <<USAGE
Omarchy Audio Recovery v${VERSION}

Usage:
  $(basename "$0")                 Preview the proposed change (default)
  $(basename "$0") --apply         Back up, apply the change, rebuild initramfs
  $(basename "$0") --rollback FILE Restore CONFIG from a backup file
  $(basename "$0") --help          Show this help
  $(basename "$0") --version       Show version

This utility only targets the forced setting:
  options snd-intel-dspcfg dsp_driver=1

It is intended for Omarchy/Arch systems using mkinitcpio. It is not a
universal Linux audio repair tool. Rebooting is always a manual action.
USAGE
}

fail() { error "$*"; exit 1; }

run_privileged() {
    if (( EUID == 0 )); then
        "$@"
    else
        sudo "$@"
    fi
}

is_arch_based() {
    [[ -r /etc/os-release ]] || return 1
    # shellcheck disable=SC1091
    source /etc/os-release
    [[ "${ID:-}" == "arch" || " ${ID_LIKE:-} " == *" arch "* ]]
}

on_error() {
    local status=$?

    error "The script stopped at line ${BASH_LINENO[0]:-unknown} (exit ${status})."

    if [[ -n "${BACKUP:-}" ]]; then
        error "A configuration backup is available at: ${BACKUP}"
        error "To restore it, run:"
        error "  $0 --rollback ${BACKUP}"
    fi

    error "Do not reboot until you have reviewed the error and current configuration."
    exit "$status"
}
trap on_error ERR

while (($#)); do
    case "$1" in
        --apply) APPLY=1; shift ;;
        --rollback)
            (($# >= 2)) || fail "--rollback requires a backup file path."
            ROLLBACK=$2
            shift 2
            ;;
        --help|-h) usage; exit 0 ;;
        --version) printf '%s\n' "$VERSION"; exit 0 ;;
        *) fail "Unknown argument: $1 (use --help)." ;;
    esac
done

if [[ -n "$ROLLBACK" && $APPLY -eq 1 ]]; then
    fail "Choose either --apply or --rollback, not both."
fi

printf '\n============================================\n'
printf '       OMARCHY AUDIO RECOVERY v%s\n' "$VERSION"
printf '============================================\n'

if ! is_arch_based; then
    warn "This release is intended for Arch-based systems such as Omarchy."
    warn "The script will not continue on a non-Arch system."
    exit 1
fi

if ! command -v mkinitcpio >/dev/null 2>&1; then
    fail "mkinitcpio was not found. This release requires the Arch mkinitcpio workflow."
fi

if (( EUID != 0 )) && ! command -v sudo >/dev/null 2>&1; then
    fail "sudo is required when the script is not run as root."
fi

if [[ -n "$ROLLBACK" ]]; then
    [[ -f "$ROLLBACK" ]] || fail "Backup file not found: $ROLLBACK"
    [[ -f "$CONFIG" ]] || fail "Configuration file not found: $CONFIG"
    info "Restoring $CONFIG from the selected backup..."
    run_privileged cp -a -- "$ROLLBACK" "$CONFIG"
    success "Configuration restored."
    info "Rebuilding initramfs..."
    run_privileged mkinitcpio -P
    success "Rollback completed. Reboot manually to load the restored configuration."
    exit 0
fi

[[ -f "$CONFIG" ]] || fail "$CONFIG does not exist. No changes were made."

info "Checking the target configuration..."
if ! run_privileged grep -Eq '^[[:space:]]*options[[:space:]]+snd-intel-dspcfg[[:space:]]+dsp_driver=1[[:space:]]*$' "$CONFIG"; then
    if run_privileged grep -Eq '^[[:space:]]*#[[:space:]]*options[[:space:]]+snd-intel-dspcfg[[:space:]]+dsp_driver=1([[:space:]]*)$' "$CONFIG"; then
        success "The targeted setting is already commented out."
        info "No configuration change or initramfs rebuild is necessary."
        exit 0
    fi
    warn "The exact active setting was not found in $CONFIG."
    warn "No changes were made. This script will not guess at other configurations."
    exit 0
fi

info "Detected the forced snd-intel-dspcfg dsp_driver=1 setting."
if (( APPLY == 0 )); then
    printf '\nDry run: no files will be changed.\n'
    printf 'Would create a timestamped backup of %s\n' "$CONFIG"
    printf 'Would comment out the forced dsp_driver=1 setting.\n'
    printf 'Would run: mkinitcpio -P\n'
    printf '\nRun with --apply to proceed.\n'
    exit 0
fi

BACKUP="${CONFIG}.backup.$(date +%Y%m%d-%H%M%S)"
info "Creating a timestamped backup..."
run_privileged cp -a -- "$CONFIG" "$BACKUP"
success "Backup saved to: $BACKUP"

info "Disabling the forced driver setting..."
run_privileged sed -i -E \
    's/^[[:space:]]*options[[:space:]]+snd-intel-dspcfg[[:space:]]+dsp_driver=1[[:space:]]*$/# options snd-intel-dspcfg dsp_driver=1/' \
    "$CONFIG"

if run_privileged grep -Eq '^[[:space:]]*options[[:space:]]+snd-intel-dspcfg[[:space:]]+dsp_driver=1[[:space:]]*$' "$CONFIG"; then
    error "Verification failed: the active setting is still present."
    error "Your backup is available at: $BACKUP"
    exit 1
fi
if ! run_privileged grep -Eq '^[[:space:]]*#[[:space:]]*options[[:space:]]+snd-intel-dspcfg[[:space:]]+dsp_driver=1([[:space:]]*)$' "$CONFIG"; then
    error "Verification failed: the expected commented setting was not found."
    error "Your backup is available at: $BACKUP"
    exit 1
fi
success "Configuration change verified."

info "Rebuilding initramfs for installed kernels (mkinitcpio -P)..."
run_privileged mkinitcpio -P
success "Initramfs rebuild completed."

printf '\n============================================\n'
success "AUDIO CONFIGURATION CHANGE APPLIED"
printf '============================================\n'
printf 'Backup: %s\n' "$BACKUP"
printf '\nReboot manually to apply the change:\n  sudo reboot\n'
printf '\nRollback command (if needed):\n  %s --rollback %q\n' "$0" "$BACKUP"
printf '\nThis change addresses one specific configuration condition; it does not guarantee that every audio issue will be fixed.\n'
