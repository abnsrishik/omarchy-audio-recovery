# Omarchy Audio Recovery

![CI](https://github.com/abnsrishik/omarchy-audio-recovery/actions/workflows/ci.yml/badge.svg?branch=main)

A small, safety-conscious recovery utility for a specific Intel SOF/ALSA configuration issue observed on Omarchy (Arch Linux).

> **Important:** This is not a universal Linux audio repair tool. It only handles one configuration condition: an active `snd-intel-dspcfg` option forcing `dsp_driver=1` in `/etc/modprobe.d/alsa-base.conf`. It should only be used when that setting is relevant to the system being diagnosed.

## What it does

When run with `--apply`, the script:

1. Checks that the system is Arch-based and that `mkinitcpio` is available.
2. Checks for `/etc/modprobe.d/alsa-base.conf`.
3. Looks for the exact active setting `options snd-intel-dspcfg dsp_driver=1`.
4. Creates a timestamped backup using `cp -a`.
5. Comments out the targeted setting.
6. Verifies that the setting is commented out.
7. Runs `mkinitcpio -P`.
8. Leaves rebooting to the user.

Without arguments, it runs in **dry-run mode** and makes no changes.

## Requirements

- Omarchy or another Arch-based Linux distribution
- Bash
- `mkinitcpio`
- `sudo` when not running as root
- Existing `/etc/modprobe.d/alsa-base.conf`

This release does not support Fedora, Ubuntu, Debian, or distributions using a different initramfs workflow.

## Usage

Clone the repository:

```bash
git clone https://github.com/abnsrishik/omarchy-audio-recovery.git
cd omarchy-audio-recovery
```

Preview the change first:

```bash
./omarchy-audio-recovery.sh
```

Apply the change:

```bash
./omarchy-audio-recovery.sh --apply
```

Reboot manually only after the script reports that the initramfs rebuild completed:

```bash
sudo reboot
```

Show help:

```bash
./omarchy-audio-recovery.sh --help
```

## Rollback

The script prints the exact backup path and a rollback command after applying the change. The general form is:

```bash
./omarchy-audio-recovery.sh --rollback /etc/modprobe.d/alsa-base.conf.backup.YYYYMMDD-HHMMSS
```

Rollback restores the selected backup and rebuilds initramfs. Reboot manually afterward.

## Safety notes

- The default mode is read-only dry run.
- The script only changes the exact targeted setting; it does not edit unrelated options.
- A timestamped backup is created before modification.
- The script does not install packages or reboot automatically.
- If the setting is absent, the script exits without guessing or changing other configuration.
- Review the script before running it with elevated privileges.
- Applying the change modifies the system's ALSA module configuration and rebuilds the initramfs. Save important work before proceeding.
- If the initramfs rebuild fails, do not reboot until the system configuration has been reviewed.

## Known limitations

- The original recovery procedure was validated on one Omarchy laptop configuration. Broad hardware compatibility has not yet been established.
- The utility does not diagnose all ALSA, SOF, PipeWire, WirePlumber, codec, firmware, or hardware failures.
- It does not automatically identify whether the forced driver setting is the cause of a user's audio failure. Users should collect diagnostics and establish that the setting is relevant before applying the change.
- It expects the exact configuration file path and `mkinitcpio` workflow used by Arch-based systems.
- The original workaround was successfully tested on one HP laptop using an Intel SOF audio controller and Realtek ALC236 codec. It has not been validated across other hardware configurations.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Please include distribution, kernel, audio controller/codec information, relevant logs, and whether the procedure was tested on real hardware. Remove personal information from logs before posting.

## License

MIT. See [LICENSE](LICENSE).
