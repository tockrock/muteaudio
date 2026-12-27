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
muteaudio [action] [target] [options]
```

Actions: `--mute` (default), `--unmute`, `--status`, `--list`. Any two actions together is a usage error.

Targets: none (default output device), `--builtin` (the built-in speaker, see section 3), `--device <name|uid>`. `--builtin` with `--device` is a usage error. `--list` takes no target.

`--device` matches an exact UID first, then a name (case-insensitive). A name shared by several devices is a usage error (exit 2) that lists their UIDs. No match is exit 3. No built-in output device (or no default output) is also exit 3.

Options: `--json`, `--verbose`, `--version`, `--help`. Use plain `--` flags.

Parse errors from swift-argument-parser (unknown flag, missing value) also exit 2, not the library's default 64.

### Exit codes

| Code | Meaning |
|---|---|
| 0 | Success |
| 1 | Unexpected error |
| 2 | Usage error |
| 3 | No matching device |
| 4 | Device does not support mute |

Code 5 was used by the removed `--strict` and is left unused.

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

`--mute`/`--unmute` print nothing on success. With `--json` they print `{"action", "device"}`, where `device` is the status object read after the change. `--verbose` messages go to stderr.

## 3. How it works (CoreAudio)

The tool never changes the default output device.

1. Enumerate devices: `kAudioHardwarePropertyDevices` on `kAudioObjectSystemObject`.
2. Keep output devices: output-scope `kAudioDevicePropertyStreams` count above 0.
3. Built-in devices: `kAudioDevicePropertyTransportType == kAudioDeviceTransportTypeBuiltIn` plus output streams (the built-in mic has the same transport type but no output streams). Never match by name or list order: names vary between Macs and are localized.
4. Data source: `kAudioDevicePropertyDataSource`, output scope. `'ispk'` internal speaker, `'hdpn'` headphones. Shown as `source`.
5. `--builtin` picks the built-in device whose data source is `'ispk'`. On the tested M1 MacBook Air the headphone jack is a separate built-in device (source `'hdpn'`) while headphones are plugged in, listed before the speaker, and each keeps its own mute (`docs/FINDINGS.md`). If no built-in device reports `'ispk'`, the first built-in device is used, for Macs where speaker and jack might be one device with switching sources (to verify: not seen yet).
6. Set mute: `kAudioDevicePropertyMute`, output scope, main element (0). Check `AudioObjectIsPropertySettable` first. If the main element is not settable, set every output channel (1 to n, count from `kAudioDevicePropertyStreamConfiguration`), but only if all of them are settable. A partial mute counts as unsupported: exit 4, nothing changed. Reading mute uses the same order: main element, else muted only if every channel with a mute is muted. The channel fallback is untested: on the tested Mac every device seen had a settable main element and no settable channels.
7. Default output device: `kAudioHardwarePropertyDefaultOutputDevice`.

Transport type labels for `--list` / `--status`: builtin, bluetooth (classic and LE), usb, hdmi, displayport, thunderbolt, airplay, virtual, aggregate, other.

## 4. Architecture

- `Package.swift`, swift-tools-version 6.4 (the latest release, checked 2026-12-21), Swift 6 language mode, platform macOS 13 (to verify minimum).
- Version string: `MuteAudioVersion.current` in `MuteAudioCore`.
- Target `MuteAudioCore` (library): CoreAudio wrappers behind a protocol (`AudioDeviceProviding`) so logic can be tested with a fake.
- Target `muteaudio` (executable): argument parsing with swift-argument-parser, calls into the core.
- Target `MuteAudioCoreTests`: logic tests (flag validation, device selection, exit-code mapping, output formatting) with a fake device layer. Real-hardware checks are manual (section 6).
- No third-party dependency other than swift-argument-parser.

## 5. Open questions (to verify)

Findings so far are from one Mac (MacBookAir10,1, M1, macOS 27.3.1); details in `docs/FINDINGS.md`.

| # | Question | Why it matters | Finding |
|---|---|---|---|
| 1 | Does the built-in output keep a separate mute state per data source (speaker vs headphones)? | Decides how `--builtin` finds the speaker while headphones are plugged in. | **Answered (M1, macOS 27.3.1):** yes, but not as data sources. The headphone jack is a separate `builtin` device (`BuiltInHeadphoneOutputDevice`) that exists only while headphones are plugged in. Speaker and headphones each keep their own mute. `--builtin` now picks the speaker by data source and the conditions were removed (decision log, 2026-12-27). Re-run on hardware (FINDINGS run 2): `--builtin` acts on the speaker with headphones plugged in, whether the headphones or the speaker is the selected output. Intel not checked. |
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
3. Plug headphones into the jack: run `--list` and `--status --builtin`. `--builtin` must report and mute the speaker, not the headphones, including when the speaker is selected as output in System Settings.
4. Connect an AirPlay speaker: run `--list` and a mute attempt (questions 3, 4).
5. Run from a Shortcut (Run Shell Script) with the full binary path.

## 7. Possible later work

- `--toggle`.
- Input devices (`--input`).
- Volume-0 fallback for devices with no mute, which needs remembered state (state file location, restore on `--unmute`).
- `--watch` mode using `AudioObjectAddPropertyListener` (act when devices connect or disconnect).
- Shell completions, man page.
- Conditions (`--if-speaker`/`--if-headphones`/`--strict`), removed from v0.1. If they come back, define them against the default output device, not the data source.
- The sound effects (alert) output device, `kAudioHardwarePropertyDefaultSystemOutputDevice`: muting the main output does not silence alerts routed elsewhere.

## 8. Decision log

| Decision | Choice | Reason |
|---|---|---|
| Name | `muteaudio` | Descriptive. No collision found in Homebrew formulae/casks or GitHub searches on 2026-12-20, using web search and the formulae.brew.sh API only. Re-check with `brew search` and `gh search repos`. |
| Default action | mute | Matches the name. |
| Default target | current default output | Least surprise. |
| Built-in detection | transport type plus output streams | Names are unstable. |
| `--builtin` target | the built-in device with data source `'ispk'`, else the first built-in device | The headphone jack can be a separate built-in device listed first (`docs/FINDINGS.md`). Decided by the owner 2026-12-27. |
| Conditions | removed for v0.1, with `--strict` and exit 5 | Speaker and headphones turned out to be separate devices with their own mute, so the conditions lost their purpose. Decided by the owner 2026-12-27. Replaces "unmet condition exits 0, `--strict` for non-zero". |
| Mute implementation | CoreAudio directly, not `osascript` | `osascript` mutes only the default output device. |
| Scope | output only for v0.1 | Keep the first release simple. |
| Distribution | own Homebrew tap first | homebrew-core generally expects notability. |
| Swift tools version | 6.4 | Latest Swift release as of 2026-12-21 (6.4.4). Swift 6 concurrency checking. |
| Conflicting flags | usage error (exit 2) | Two actions, `--builtin` with `--device`, list with a target. Default chosen 2026-12-21, owner to confirm. |
| Ambiguous `--device` name | usage error (exit 2), lists UIDs | The user must say which one. Default chosen 2026-12-21, owner to confirm. |
| Partial channel mute | exit 4, nothing changed | Half-muted output is surprising. Default chosen 2026-12-21, owner to confirm. |
| No built-in output | exit 3 | Same as any missing target. |
| `--list --json` | array of status objects plus `isDefault` | Reuses the status shape. Default chosen 2026-12-21, owner to confirm. |
| `--mute`/`--unmute` output | silent, `--json` prints a result object | Quiet for Shortcuts; scripts can still read the outcome. |
