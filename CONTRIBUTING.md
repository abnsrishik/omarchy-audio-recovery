# Contributing

Thanks for helping improve Omarchy Audio Recovery.

## Before opening an issue

- Confirm that you are using Omarchy or an Arch-based distribution.
- State your distribution and kernel version.
- Include the audio controller and codec when known.
- Describe whether speakers, headphones, microphone, or all devices are affected.
- Include relevant diagnostic output, with personal information removed.
- Do not run `--apply` merely because audio is broken. First establish that the targeted `dsp_driver=1` setting is present and relevant.

## Changes

- Keep the recovery procedure narrowly scoped.
- Never add destructive changes without backups and clear rollback instructions.
- Keep dry-run as the default.
- Do not reboot automatically.
- Explain distribution and hardware assumptions in the README.
- Test shell syntax with `bash -n omarchy-audio-recovery.sh`.

## Pull requests

Describe the problem, the exact change, how it was tested, and the hardware/distribution used. Clearly label untested changes.
