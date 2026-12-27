# muteaudio

Mute or unmute a macOS audio **output device** from the command line, without switching away from the device you are listening to.

The motivating case: your AirPods are the active output, but you want the MacBook's built-in speaker to stay silent. `muteaudio --builtin` sets mute on the built-in speaker through CoreAudio. No Bluetooth toggling, no output-switch blip.

> **Status:** pre-release. The interface below is the planned v0.1 and may change. See [docs/DESIGN.md](docs/DESIGN.md) for the full spec and open questions.

## Usage

```sh
muteaudio                        # mute the current default output device
muteaudio --unmute               # unmute it
muteaudio --builtin              # mute the built-in speaker, even if AirPods or headphones are active
muteaudio --builtin --unmute
muteaudio --status --builtin     # show mute state
muteaudio --list                 # list output devices
```

Defaults: the action is **mute**, the target is the **current default output device**.

| Flag | Meaning |
|---|---|
| `--mute` / `--unmute` | Action. Mute is the default. Using both is an error. |
| `--status` | Print the mute state instead of changing it. |
| `--list` | List output devices with transport type and mute state. |
| `--builtin` | Target the built-in speaker. |
| `--device <name\|uid>` | Target a specific device (UID preferred). |
| `--json`, `--verbose` | Output control. |

Exit codes are in the design doc.

## Install

Planned: Homebrew tap and source build.

```sh
swift build -c release
```

## Use with Shortcuts

Add a **Run Shell Script** action (pass input as arguments) to a shortcut such as "Set Mute":

```sh
if [ "$1" = "true" ]; then
  /opt/homebrew/bin/muteaudio --builtin --mute
else
  /opt/homebrew/bin/muteaudio --builtin --unmute
fi
```

## Limitations

- Output devices only. Microphones are out of scope for now.
- Mute depends on the device driver. Devices without a settable mute exit with an error.
- Mute is a device setting and sticks: it survives sleep, reboot and reconnects until you unmute.
- On some Macs the headphone jack shows up as its own device while headphones are plugged in, with its own mute. `--builtin` always targets the speaker; use `--list` and `--device` for the headphones.
- macOS shows no muted indicator for Bluetooth devices such as AirPods, so a muted pair just sounds silent.
- System alert sounds can go to a separate sound effects device (System Settings › Sound), so muting the main output may not silence them.

## Related tools

- [SwitchAudioSource](https://github.com/deweller/switchaudio-osx): switch the active device, `-m` mute flag.
- [device-volume-adjuster](https://github.com/jonomuller/device-volume-adjuster), [mac-volume](https://github.com/akrabat/mac-volume): per-device volume.

## License

TBD
