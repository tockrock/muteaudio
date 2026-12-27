# muteaudio: hardware findings

Results of the manual verification plan in `docs/DESIGN.md` section 6. Device names and UIDs that identify a person's own hardware are left out; Apple's generic built-in UIDs are kept because they are the same on every Mac of a model.

## Run 1: 2026-12-27

- macOS 27.3.1 (26C91)
- Mac: MacBookAir10,1 (MacBook Air, M1, Apple Silicon)
- muteaudio `0.1.0-dev`, release build of branch `implement-v0.1` (commit `a29727c`)
- After this run, `--builtin` was changed to pick the speaker by data source, and the conditions (`--if-speaker`, `--if-headphones`, `--strict`) were removed (DESIGN.md decision log, 2026-12-27). The results below describe the code at `a29727c`.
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

### Follow-up checks (same day, same Mac)

Run after the device split was found, to see what a fix would need.

Speaker targeted while headphones are plugged in:
- Speaker unmuted, then headphones plugged in: the headphone device became default, and the speaker stayed unmuted.
- `--mute --device BuiltInSpeakerDevice` with headphones plugged in: exit 0, `main true, channels [false, false]`. The headphones kept playing, unaffected. The speaker device still reports source `speaker` while it is not the default.
- Headphones unplugged: the speaker was muted and silent. `--unmute --device BuiltInSpeakerDevice` brought the sound back.

Speaker as output while headphones are plugged in:
- System Settings > Sound > Output lists both the headphones (type "headphone port") and the speaker (type "built-in") while headphones are plugged in.
- Selecting the speaker moves audio to it, and it stays there. `--list` then marks the speaker as default, but `--builtin` still resolves to the headphone device, which is listed first. So `--mute --builtin` would leave the audible speaker playing, and `--if-speaker` would report "not met".
- The headphone device came first in `--list` in all four plug-ins observed, whichever device was the default.

Sound effects device:
- Sound settings has a separate sound effects output device (the default system output device in CoreAudio). Its menu offers "selected sound output device" (follow the main output) plus each device.
- Here it was pinned to the headphones. When the main output moved to the speaker, alerts stayed on the headphones. It is unknown whether macOS pinned it when the headphones were plugged in or it was set earlier.
- muteaudio does not read this device. Muting the main output device does not silence alerts if they go to another device.

Mute set from the system UI:
- With the headphones default, F10 muted only the headphone device. The speaker's mute did not change. F10 unmute also persisted across unplug and replug.

Bluetooth (AirPods):
- `--mute --device <uid>` on the AirPods: exit 0, `main true, channels [false, false]`, audibly silent. `--unmute` brought the sound back. They report no data source (`source -`).
- While the AirPods are default and muted, the menu bar shows only the AirPods icon, not a muted state. Unlike the built-in devices, the mute is not visible anywhere in the menu bar.
- Speaker muted and AirPods muted, AirPods put in the case for about 10 s and reconnected: both stayed muted, and the AirPods were silent after reconnecting. The speaker's mute also survived the AirPods connecting.

## Run 2: 2026-12-27, re-run of check 3

- Same Mac, macOS and devices as run 1 (wired headphones in the jack; AirPods not connected).
- muteaudio `0.1.0-dev`, release build of `implement-v0.1` at `d27f223`: `--builtin` picks the built-in device whose data source is the speaker, and `--if-speaker`, `--if-headphones` and `--strict` are removed.
- Removed flags: `--mute --if-speaker`, `--mute --if-headphones` and `--mute --strict` each exit 2 (usage error).

### A. Headphones as output

Speaker muted beforehand, headphones plugged in and playing. `--list` showed the headphone device first and as default, the speaker second.

| Command | Target (`--verbose`) | Result | Exit |
|---|---|---|---|
| `--status --builtin` | speaker (`source speaker`) | speaker `muted: true` | 0 |
| `--unmute --builtin` | speaker | speaker `muted: false`, headphones unchanged and still playing | 0 |
| `--mute --builtin` | speaker | speaker `muted: true`, headphones unchanged and still playing | 0 |

The default output stayed on the headphones throughout.

### B. Speaker selected as output, headphones still plugged in

The speaker was selected in System Settings > Sound > Output and stayed the default. It was silent at first, confirming the mute set in part A.

| Command | Target (`--verbose`) | Result | Exit |
|---|---|---|---|
| `--status --builtin` | speaker | speaker `muted: true` | 0 |
| `--unmute --builtin` | speaker | speaker `muted: false`, audible | 0 |
| `--mute --builtin` | speaker | speaker `muted: true`, silent right away | 0 |

The default output stayed on the speaker, and the headphone device stayed `muted: false` throughout.

### Result

Check 3 passes: with headphones plugged in, `--builtin` reports, mutes and unmutes the speaker, whether the headphones or the speaker is the selected output. List order and the default device no longer affect the target. The fallback (no built-in device reporting the speaker source) was not exercised, since this Mac always reported it.
