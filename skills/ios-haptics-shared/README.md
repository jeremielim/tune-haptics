# Shared files for the haptic skills

This folder is not a skill. It holds the rules that three skills share, and the tuner that two of them offer:

- [`review-ios-haptics`](../review-ios-haptics): review the haptics in an app. Read-only.
- [`add-ios-haptics`](../add-ios-haptics): add or change the haptic for one moment.
- [`design-haptic-pattern`](../design-haptic-pattern): write or tune one custom `.ahap` pattern.

Each skill has a copy of these files in its own `shared/` folder, so each skill works when it is installed alone.

## Change a rule

1. Edit the file here. Do not edit a copy in a skill's `shared/` folder: the next sync writes over it.
2. Copy the files to the three skills:

   ```sh
   sh skills/ios-haptics-shared/sync.sh
   ```

3. Run the checks. `check_skill_code.sh` fails when a copy is not the same as the file here.

   ```sh
   sh skills/ios-haptics-evals/check_skill_code.sh
   ```

| File | What it holds |
| --- | --- |
| `rules.md` | Verdicts, system feedback, wiring and the checks. |
| `pattern-limits.md` | The limits for a custom pattern. |
| `materials.md` | How to get a custom pattern's values from an image, a motion, a sound or a drag, and from the app's style. |
| `video.md` | How to find the moments in a video or a screen recording, and what wins when picture and sound do not agree. |
| `video-frames.sh` | Turns a video into sheets of frames, with the time of each frame. Needs `ffmpeg`. |
| `measure-sound.py` | Measures a sound file: the start, the level, the pitch and the hardness of each hit. Needs only Python. |
| `SOURCES.md` | Where each rule comes from. |
| `tuner/tuner.md` | Feel and polish haptics in the app: the steps for the agent. Only in `add-ios-haptics` and `design-haptic-pattern`. |
| `tuner/TuneHaptics.swift` | A copy of the tuner from the Swift package (see below). The agent copies it into the app, as a temporary file: one sheet with the app's own button at the top, a Pad and a Timeline for a custom pattern, a row to pick a system haptic, and a slider for each number. It holds several haptics at once. |
| `tuner/pull-values.sh` | A copy from the Swift package. Waits for Save, then copies the tuned values off the iPhone with `xcrun devicectl`. |

## Change the tuner

The tuner's code lives in the Swift package at the top of this repo: [`Sources/TuneHaptics/TuneHaptics.swift`](../../Sources/TuneHaptics/TuneHaptics.swift) and [`Tools/pull-values.sh`](../../Tools/pull-values.sh). Edit those two files there, not here. `sync.sh` copies them into `tuner/` and into the two skills, and `check_skill_code.sh` fails when a copy is not the same.

The example app in [`Example`](../../Example) uses the Swift package, so a change there shows in the app.
