# Recovery procedure explained

## Original failure context

The initial use case involved an Omarchy laptop with an Intel audio controller and Realtek ALC236 codec. The observed failure included ALSA exposing no sound cards and PipeWire falling back to an automatic null sink. The successful local recovery was to stop forcing `snd-intel-dspcfg` to use `dsp_driver=1`, rebuild initramfs, and reboot.

These observations describe one tested machine and must not be generalized to all Intel/Realtek systems.

## What the utility changes

It comments out this exact active line in `/etc/modprobe.d/alsa-base.conf`:

```conf
options snd-intel-dspcfg dsp_driver=1
```

The script then runs:

```bash
sudo mkinitcpio -P
```

The script does not select a replacement driver mode. It removes the explicit forced setting and leaves driver selection to the system's normal configuration.

## Before applying

Confirm the target line is present and that the user's symptoms and diagnostics make this workaround relevant. A missing audio device can have many causes, including kernel driver, firmware, codec, ALSA, PipeWire, WirePlumber, or hardware issues.
