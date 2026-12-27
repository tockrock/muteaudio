# muteaudio: hardware findings

Results of the manual verification plan in `docs/DESIGN.md` section 6. Device names and UIDs that identify a person's own hardware are left out; Apple's generic built-in UIDs are kept because they are the same on every Mac of a model.

## Run 1: 2026-12-27

- macOS 27.3.1 (26C91)
- Mac: MacBookAir10,1 (MacBook Air, M1, Apple Silicon)
- muteaudio `0.1.0-dev`, release build of branch `implement-v0.1` (commit `a29727c`)
- Devices: built-in speaker, built-in 3.5 mm headphone jack with wired headphones, Bluetooth earbuds (AirPods), a third-party virtual loopback driver. No AirPlay device available.
- System language Japanese, so built-in device names are localized.

### Device list

- Speaker only: two output devices, the built-in speaker (`BuiltInSpeakerDevice`, `builtin`, source `speaker`, default) and the virtual driver (`virtual`).
- AirPods connected: they appear as a third device (`bluetooth`) and become the default. After they disconnect they disappear from the list.
- Wired headphones plugged in: a **separate** device `BuiltInHeadphoneOutputDevice` appears (transport `builtin`, source `headphones`) and becomes the default. The speaker device stays in the list with its own mute state. When unplugged, the headphone device disappears.
- Built-in device names are localized (Japanese here), which confirms that matching by name would be unreliable.

### 1. Built-in speaker only

- `--mute --builtin` and `--unmute --builtin`: audio stopped and resumed right away. Status matched each time. Exit 0.
- `--verbose`: `mute settable: main true, channels [false, false]`. The main element is settable, the per-channel elements are not, so the channel fallback is never used (and would not work) on this Mac. The headphone device shows the same pattern.
- UI: no on-screen volume overlay. The menu bar volume icon changes to muted, since the speaker is the default output here.

### 2. AirPods active, `--builtin` mute

- The default output stayed on the AirPods before and after (`--list`). The AirPods kept playing with no audible change.
- No on-screen change at all: no overlay, and the menu bar icon was unaffected.
- After the AirPods disconnected, the speaker became the default, was still muted and stayed silent when playback resumed. The menu bar then showed muted. (macOS paused playback by itself when the AirPods were removed.)

### 3. Wired headphones in the jack

- The headphones show up as their own `builtin` device with source `headphones`, not as a data source change on the speaker device.
- Speaker muted, then headphones plugged in: the headphones played audibly (`muted: false`), and the speaker device stayed `muted: true`. Mute does not carry over between speaker and headphones.
- With headphones plugged in, `--builtin` resolved to the **headphone device**, because selection takes the first `builtin` output device and the headphone device is listed first. `--mute --builtin` muted the headphones, and the menu bar headphone icon showed a slash.
- Headphones muted, unplugged: the speaker (still muted) stayed silent. Plugged back in: the headphones were still muted.

### 4. AirPlay

Not run: no AirPlay device available. Questions 3 and 4 stay open.

### 5. Conditions

With headphones plugged in (`--builtin` resolves to the headphone device, source `headphones`):

| Command | Result | Exit |
|---|---|---|
| `--unmute --if-speaker` | not met, `performed: false` | 0 |
| `--unmute --if-speaker --strict` | not met | 5 |
| `--unmute --if-headphones` | met, headphones unmuted, audible | 0 |

With only the speaker (source `speaker`):

| Command | Result | Exit |
|---|---|---|
| `--unmute --if-headphones` | not met | 0 |
| `--unmute --if-headphones --strict` | not met | 5 |
| `--unmute --if-speaker` | met, speaker unmuted, audible | 0 |

Exit codes match the spec. But because of the device split, `--if-speaker` can never be met while headphones are plugged in, and `--if-headphones` acts on the headphones, not on the speaker.

### 6. Shortcuts

- Run Shell Script (zsh) with the full binary path and `--mute --builtin`: the speaker muted, and there was no error or permission prompt.
- `--mute --if-headphones --strict` with the speaker active (exit 5): Shortcuts reported an error showing the stderr text `muteaudio: condition not met: --if-headphones, but the active source is speaker`. This confirms the reason for exiting 0 on an unmet condition by default.

### Persistence

- Sleep (about 30 s): the speaker stayed muted.
- Reboot: the speaker stayed muted.
- Headphone unplug and replug: the headphone device kept its mute state.
