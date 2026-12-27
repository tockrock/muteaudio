# muteaudio: design

Status: draft. Items marked **(to verify)** are assumptions that need testing on real hardware. Record results in `docs/FINDINGS.md` and update this file.

## 1. Goals and non-goals

Goals
- Set mute on a chosen macOS output device without changing the default output device.
- Make "mute the built-in speaker while AirPods are active" a one-liner, usable from Shortcuts.
- Be safe to script: predictable exit codes, JSON output, no surprises.

Non-goals (v0.1)
- Microphones / input devices.
- Volume control, per-app audio, device switching.
- Daemon or menu bar app.
- Controlling other system settings (display sleep and similar). If that is ever wanted, it is a different tool or a later umbrella.

## 2. CLI specification

```
muteaudio [action] [target] [conditions] [options]
```

Actions: `--mute` (default), `--unmute`, `--status`, `--list`. Any two actions together is a usage error.

Targets: none (default output device), `--builtin`, `--device <name|uid>`. `--builtin` with `--device` is a usage error. `--list` takes no target.

`--device` matches an exact UID first, then a name (case-insensitive). A name shared by several devices is a usage error (exit 2) that lists their UIDs. No match is exit 3. No built-in output device (or no default output) is also exit 3.

Conditions (imply `--builtin`): `--if-speaker`, `--if-headphones`. Both together is a usage error. Conditions apply only to `--mute`/`--unmute`, so with `--status`, `--list` or `--device` they are a usage error. A device with no readable data source never meets a condition.

Options: `--strict`, `--json`, `--verbose`, `--version`, `--help`. Use plain `--` flags. `--strict` without a condition is allowed and has no effect.

Parse errors from swift-argument-parser (unknown flag, missing value) also exit 2, not the library's default 64.

### Exit codes

| Code | Meaning |
|---|---|
| 0 | Success, or a condition was not met and `--strict` is off |
| 1 | Unexpected error |
| 2 | Usage error |
| 3 | No matching device |
| 4 | Device does not support mute |
| 5 | Condition not met and `--strict` is on |

Rationale for 0 on an unmet condition: Shortcuts shows any non-zero exit as an error, and "nothing to do" is not a failure.

### Output

`--status`:

```
device:    MacBook Pro Speakers
uid:       BuiltInSpeakerDevice
transport: builtin
source:    speaker
muted:     true
```

`--status --json` prints one object with the same fields (`device`, `uid`, `transport`, `source`, `muted`). An unknown `source` or `muted` is `-` / `unknown` in text and `null` in JSON. `--list` prints one line per output device and marks the default with `*`. `--list --json` prints an array of the status objects, each with `isDefault` added. Exact example values above are illustrative.

`--mute`/`--unmute` print nothing on success. With `--json` they print `{"action", "performed", "device"}`, where `performed` is false when a condition was not met and `device` is the status object read after the change. `--verbose` messages go to stderr.

## 3. How it works (CoreAudio)

The tool never changes the default output device.

1. Enumerate devices: `kAudioHardwarePropertyDevices` on `kAudioObjectSystemObject`.
2. Keep output devices: output-scope `kAudioDevicePropertyStreams` count above 0.
3. Built-in device: `kAudioDevicePropertyTransportType == kAudioDeviceTransportTypeBuiltIn` plus output streams (the built-in mic has the same transport type but no output streams). Never match by name: names vary between Macs and change when headphones are plugged in.
4. Active source (speaker vs headphones): `kAudioDevicePropertyDataSource`, output scope. `'ispk'` internal speaker, `'hdpn'` headphones. `kAudioDevicePropertyDataSources` lists the options and `kAudioDevicePropertyDataSourceNameForIDCFString` gives readable names.
5. Set mute: `kAudioDevicePropertyMute`, output scope, main element (0). Check `AudioObjectIsPropertySettable` first. If the main element is not settable, set every output channel (1 to n, count from `kAudioDevicePropertyStreamConfiguration`), but only if all of them are settable. A partial mute counts as unsupported: exit 4, nothing changed. Reading mute uses the same order: main element, else muted only if every channel with a mute is muted.
6. Default output device: `kAudioHardwarePropertyDefaultOutputDevice`.

Transport type labels for `--list` / `--status`: builtin, bluetooth (classic and LE), usb, hdmi, displayport, thunderbolt, airplay, virtual, aggregate, other.

## 4. Architecture

- `Package.swift`, swift-tools-version 6.4 (the latest release, checked 2026-12-21), Swift 6 language mode, platform macOS 13 (to verify minimum).
- Version string: `MuteAudioVersion.current` in `MuteAudioCore`.
- Target `MuteAudioCore` (library): CoreAudio wrappers behind a protocol (`AudioDeviceProviding`) so logic can be tested with a fake.
- Target `muteaudio` (executable): argument parsing with swift-argument-parser, calls into the core.
- Target `MuteAudioCoreTests`: logic tests (flag validation, condition evaluation, exit-code mapping) with a fake device layer. Real-hardware checks are manual (section 6).
- No third-party dependency other than swift-argument-parser.

## 5. Open questions (to verify)

Findings so far are from one Mac (MacBookAir10,1, M1, macOS 27.3.1); details in `docs/FINDINGS.md`.

| # | Question | Why it matters | Finding |
|---|---|---|---|
| 1 | Does the built-in output keep a separate mute state per data source (speaker vs headphones)? | Decides whether `--if-speaker` can mute the speaker while headphones are plugged in, or can only act when speaker is active. | **Answered (M1, macOS 27.3.1):** yes, but not as data sources. The headphone jack is a separate `builtin` device (`BuiltInHeadphoneOutputDevice`) that exists only while headphones are plugged in. Speaker and headphones each keep their own mute. `--builtin` currently picks the headphone device when it is present (spec change pending). Intel not checked. |
| 2 | Is main-element mute settable on the built-in output on Apple Silicon and Intel? Or only per channel? | Determines the fallback path. | **Answered for Apple Silicon (M1):** main element settable, channels not settable, on both the speaker and the headphone device. Intel not checked. |
| 3 | Do AirPlay devices appear in the CoreAudio device list while idle? | Affects `--list` and `--device` for AirPlay. | Open: no AirPlay device was available. |
| 4 | Do AirPlay devices, HomePods, HDMI and USB devices expose a settable mute? | Determines how often exit code 4 occurs. | Partly answered: Bluetooth (AirPods) exposes a settable main-element mute, and the built-in headphone device does too. AirPlay, HomePod, HDMI and USB not tested. |
| 5 | Does muting the built-in device while AirPods are default have any audible or UI side effect (menu bar volume, HUD)? | User experience. | **Answered:** no audible or visible effect while the AirPods are default. The menu bar icon shows the mute state of the default device only, and only for built-in devices: a muted AirPods pair shows no muted state. No volume overlay appears in any case. |
| 6 | Does mute persist across sleep, reboot and device reconnect? | Decides if documentation needs a note. | **Answered:** the speaker mute persisted across sleep and reboot, and the headphone mute persisted across unplug and replug. Both the AirPods mute and the speaker mute persisted across an AirPods reconnect. |
| 7 | Minimum macOS version that supports every property used. | Package platform setting. | Open: only macOS 27.3.1 tested. |

## 6. Verification plan (manual, on hardware)

Run each with `--verbose` once implemented, and record the outcome in `docs/FINDINGS.md` with macOS version, Mac model and devices used.

1. Built-in speaker only: mute, unmute, status. Confirm audible effect.
2. AirPods active: `--builtin` mute. Confirm AirPods keep playing, then disconnect AirPods and confirm the speaker is silent.
3. Plug headphones into the jack: run `--status --builtin` (source should be headphones). Test whether mute set while on speaker persists after plugging in headphones (question 1).
4. Connect an AirPlay speaker: run `--list` and a mute attempt (questions 3, 4).
5. Run `--if-speaker` and `--if-headphones` with each source active, with and without `--strict`.
6. Run from a Shortcut (Run Shell Script) with the full binary path.

## 7. Possible later work

- `--toggle`.
- Input devices (`--input`).
- Volume-0 fallback for devices with no mute, which needs remembered state (state file location, restore on `--unmute`).
- `--watch` mode using `AudioObjectAddPropertyListener` (act when devices connect or disconnect).
- Shell completions, man page.

## 8. Decision log

| Decision | Choice | Reason |
|---|---|---|
| Name | `muteaudio` | Descriptive. No collision found in Homebrew formulae/casks or GitHub searches on 2026-12-20, using web search and the formulae.brew.sh API only. Re-check with `brew search` and `gh search repos`. |
| Default action | mute | Matches the name. |
| Default target | current default output | Least surprise. |
| Built-in detection | transport type plus output streams | Names are unstable. |
| Unmet condition | exit 0, `--strict` for non-zero | Shortcuts shows non-zero as an error. |
| Mute implementation | CoreAudio directly, not `osascript` | `osascript` mutes only the default output device. |
| Scope | output only for v0.1 | Keep the first release simple. |
| Distribution | own Homebrew tap first | homebrew-core generally expects notability. |
| Swift tools version | 6.4 | Latest Swift release as of 2026-12-21 (6.4.4). Swift 6 concurrency checking. |
| Conflicting flags | usage error (exit 2) | Status/list with mute/unmute, list with a target, conditions with status/list/`--device`. Default chosen 2026-12-21, owner to confirm. |
| Ambiguous `--device` name | usage error (exit 2), lists UIDs | The user must say which one. Default chosen 2026-12-21, owner to confirm. |
| Partial channel mute | exit 4, nothing changed | Half-muted output is surprising. Default chosen 2026-12-21, owner to confirm. |
| No built-in output | exit 3 | Same as any missing target. |
| `--list --json` | array of status objects plus `isDefault` | Reuses the status shape. Default chosen 2026-12-21, owner to confirm. |
| `--mute`/`--unmute` output | silent, `--json` prints a result object | Quiet for Shortcuts; scripts can still read the outcome. |
