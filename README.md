# muteaudio

Mute or unmute a macOS audio **output device** from the command line, without switching away from the device you are listening to.

The motivating case: your AirPods are the active output, but you want the MacBook's built-in speaker to stay silent. `muteaudio --builtin` sets mute on the built-in device through CoreAudio. No Bluetooth toggling, no output-switch blip.

> **Status:** pre-release. The interface below is the planned v0.1 and may change. See [docs/DESIGN.md](docs/DESIGN.md) for the full spec and open questions.

## Usage

```sh
muteaudio                        # mute the current default output device
muteaudio --unmute               # unmute it
muteaudio --builtin              # mute the built-in device, even if AirPods are active
muteaudio --builtin --unmute
muteaudio --unmute --if-speaker  # unmute only if the internal speaker is the active source
muteaudio --status --builtin     # show mute state
muteaudio --list                 # list output devices
```

Defaults: the action is **mute**, the target is the **current default output device**.

| Flag | Meaning |
|---|---|
| `--mute` / `--unmute` | Action. Mute is the default. Using both is an error. |
| `--status` | Print the mute state instead of changing it. |
| `--list` | List output devices with transport type and mute state. |
| `--builtin` | Target the built-in output device. |
| `--device <name\|uid>` | Target a specific device (UID preferred). |
| `--if-speaker` / `--if-headphones` | Act only if the built-in output's active source matches. Implies `--builtin`. |
| `--strict` | Exit non-zero when a condition is not met. |
| `--json`, `--verbose` | Output control. |

An unmet `--if-*` condition changes nothing and exits `0`, unless `--strict` is set. Full exit codes are in the design doc.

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
- Built-in speaker and headphone jack are one device, so mute may affect both.

## Related tools

- [SwitchAudioSource](https://github.com/deweller/switchaudio-osx): switch the active device, `-m` mute flag.
- [device-volume-adjuster](https://github.com/jonomuller/device-volume-adjuster), [mac-volume](https://github.com/akrabat/mac-volume): per-device volume.

## License

TBD
