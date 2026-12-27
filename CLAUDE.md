# CLAUDE.md

Guidance for Claude Code working in this repository.

## What this is

`muteaudio` is a small open-source macOS CLI (Swift, SwiftPM) that mutes or unmutes a chosen audio **output device** via CoreAudio, without switching the default output. Primary use: silence the built-in speaker while AirPods stay active.

Read these first:
- `docs/DESIGN.md`: the spec, CoreAudio approach, open questions, decision log. This is the source of truth for behavior.
- `README.md`: user-facing summary. Keep it in sync with the design, but keep it short.

## Current state

Steps 1 to 5 below are done, with step 5 run on one Mac (M1, macOS 27.3.1) and recorded in `docs/FINDINGS.md`. AirPlay (open questions 3 and 4), Intel and the minimum macOS version are still untested. Main finding: on that Mac the headphone jack is a separate `builtin` device. The owner decided (2026-12-27) that `--builtin` targets the speaker by data source and that `--if-speaker`/`--if-headphones`/`--strict` and exit 5 are removed. Both are implemented, and DESIGN.md section 6 check 3 was re-run on hardware and passes (`docs/FINDINGS.md` run 2). Steps 6 and 7 can start. Claims still marked **(to verify)** in the design doc are unverified assumptions.

## Ground rules

- Never change the default output device. Never use `osascript`/AppleScript for mute (it only affects the default device).
- Output devices only in v0.1. No volume, input, switching or daemon features.
- Identify the built-in device by transport type plus output streams, never by name.
- Only dependency: `swift-argument-parser`. Ask before adding anything else.
- No `sudo`, no entitlements, no private APIs.
- Keep CoreAudio calls behind a protocol in `MuteAudioCore` so logic is unit-testable with a fake.
- Do not state macOS behavior as fact unless you ran it on this machine. Record observations in `docs/FINDINGS.md` (macOS version, Mac model, devices) and update the open-questions table in `docs/DESIGN.md`.
- Do not commit secrets, local paths or personal device names/UIDs in tests, fixtures or docs.
- Ask the owner before: choosing the license, publishing a release, creating the Homebrew tap, or changing exit codes or flag names.

## Commands

```sh
swift build
swift test
swift run muteaudio --list
swift build -c release
```

## Suggested order of work

1. `Package.swift`, targets `MuteAudioCore`, `muteaudio`, `MuteAudioCoreTests`, platform macOS 13. `.gitignore` is already present.
2. Core: device enumeration, output-stream check, transport type, default output, data source, mute get/set with settable checks and the channel fallback.
3. CLI: argument parsing and validation per the spec (conflicts, exit codes 0 to 4), `--list`, `--status`, `--json`, `--verbose`.
4. Unit tests with a fake `AudioDeviceProviding`: flag validation, device selection, exit-code mapping, output formatting.
5. Run the manual verification plan in `docs/DESIGN.md` section 6 with the owner (needs their hardware: AirPods, headphones, an AirPlay speaker if available). Write `docs/FINDINGS.md`. Update the spec where reality differs.
6. CI: GitHub Actions on `macos-latest` running `swift build` and `swift test`.
7. Release prep: version flag, changelog, universal binary build, tag. Then ask the owner about the Homebrew tap.

Stop and report after step 5, with the findings and any spec changes, before doing steps 6 and 7.

## Before publishing

- Re-check the name: `brew search muteaudio`, `brew search --casks muteaudio`, `gh search repos muteaudio`.
- Owner picks the license. Add `LICENSE` and update the README.
- Replace placeholders (repo URL, tap name) in the README.

## Style

- Swift API Design Guidelines. Small files, no clever abstractions.
- Errors are typed and map to the documented exit codes.
- Plain `--` flags only.
- stdout for results, stderr for messages and errors.
