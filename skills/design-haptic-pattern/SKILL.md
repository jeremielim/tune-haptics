---
name: design-haptic-pattern
description: Writes or tunes one custom Core Haptics pattern, an `.ahap` file, for an iOS app. Use when asked for an `.ahap` file, a haptic that follows a sound, an animation or a video, a signature haptic, a texture, to shorten or tune an existing `CHHapticEngine` pattern, or to feel and polish a custom pattern inside the app on an iPhone. To decide if a moment needs a haptic, or to wire one in, use add-ios-haptics. iOS only.
---

# Design a haptic pattern

Read [`shared/pattern-limits.md`](shared/pattern-limits.md) first.

## 0. A new pattern, or one that exists?

| The request | Do |
| --- | --- |
| Asks to feel, tune or polish a pattern that is already in the app, on the iPhone | Follow [`shared/tuner/tuner.md`](shared/tuner/tuner.md). Skip steps 1 to 5: the person judges by hand, so a new pattern from you throws away what they have. |
| States a change to a pattern that exists: "shorten it", "make it softer" | Edit it where it is, in its `.ahap` file or its Swift code. Change only what the request names, and keep the rhythm, because people know a pattern by its rhythm. Check `pattern-limits.md`, then go to step 5. |
| Comes from `add-ios-haptics` | Go to step 1. That skill already decided that the moment is custom. |
| Asks for a new pattern | Do "Does it need a custom pattern?" below. |

### Does it need a custom pattern?

Read "When a moment goes custom" in [`shared/rules.md`](shared/rules.md). If the moment has none of those reasons, a system feedback is better: say which one ("System feedback" in `rules.md`), and do not write the pattern. A feel that follows the finger with a strength that changes all the time is code, not a file: use `add-ios-haptics`.

## 1. Name the object, its material and its style

Before any number, write one line: "This is meant to feel like ___." Fill it with a real object or action. A pattern with no model reads as a fault.

| Meant to feel like | Events | Intensity | Sharpness |
| --- | --- | --- | --- |
| A light switch, a key | 1 tap | 0.6 | 0.8 |
| A tick of a dial | 1 tap | 0.35 | 0.75 |
| A soft thud, a drop on a cushion | 1 tap | 0.7 | 0.15 |
| A stamp, a heavy door | 1 tap | 1.0 | 0.3 |
| A knock on wood | 2 taps, 0.12 s apart | 0.8, 0.8 | 0.4 |
| A heartbeat | 2 taps, 0.14 s apart | 1.0, 0.7 | 0.3 |
| A latch that closes | 2 taps, 0.16 s apart | 0.4, 1.0 | 0.6, 0.8 |
| A rise, a charge | 1 hold of 0.3 s, intensity ramps 0.2 to 0.8 | curve | 0.4 |

The one-tap rows are for textures and for game content only (see "Keep the app's patterns apart" in `pattern-limits.md`).

Then look at the thing on screen. If it has a sound file, measure it before you name the object: `python3 shared/measure-sound.py <sound file>`, in the folder of this skill. Read [`shared/materials.md`](shared/materials.md) to turn them into values. The table above gives the rhythm and a first value. When the table and the material disagree, use the material.

**Done when** you can write one line with the object, its dials and the style: "A rubber ball that lands: soft, medium force, no ring. Stylized."

## 2. Pick a rhythm that is free

Read the app's haptic home and its `.ahap` files. List their rhythms as in "Keep the app's patterns apart" in `pattern-limits.md`. Choose a rhythm that no haptic with a different meaning uses.

## 3. With a sound or a video

With a video or a screen recording, follow [`shared/video.md`](shared/video.md) first: it gives the contact times, and says what wins when the picture and the sound do not agree. Do it before step 1 when the video is the only place that shows the thing. `video.md` then sets the taps, also for a video with no sound. Do not put the video's `sound.wav` in the pattern: it is a recording of everything that played, not a sound of the app.

The rest of this step is for a sound file with no video, or for a person who asks the haptic to follow the sound of the video.

Put one tap on each strong beat of the sound, at the same time as the beat. The feel keeps the sound's tempo. It does not trace the sound's waveform: Apple's own payment haptic is two plain taps under a longer chime.

Take the beat times, the level and the hardness from `measure-sound.py` (step 1). With no file, ask for them.

To keep the sound and the feel together, put the app's sound file in the pattern as an `AudioCustom` event, at the same `Time` as its tap. The engine then times both. The sound file goes in the app bundle:

```json
{ "Event": { "Time": 0.0, "EventType": "AudioCustom", "EventWaveformPath": "sent.wav",
             "EventParameters": [ { "ParameterID": "AudioVolume", "ParameterValue": 0.8 } ] } }
```

## 4. Write the file

```json
{
  "Version": 1.0,
  "Metadata": { "Project": "MyApp", "Description": "Message sent. Meant to feel like a knock on wood." },
  "Pattern": [
    { "Event": { "Time": 0.0, "EventType": "HapticTransient",
                 "EventParameters": [ { "ParameterID": "HapticIntensity", "ParameterValue": 0.8 },
                                      { "ParameterID": "HapticSharpness", "ParameterValue": 0.4 } ] } },
    { "Event": { "Time": 0.12, "EventType": "HapticTransient",
                 "EventParameters": [ { "ParameterID": "HapticIntensity", "ParameterValue": 0.8 },
                                      { "ParameterID": "HapticSharpness", "ParameterValue": 0.4 } ] } }
  ]
}
```

For a hold that ramps, copy the `ParameterCurve` from the ring in `materials.md`. The event's own intensity is the top, and the curve multiplies it (0 to 1) over time.

The first event is at `Time` 0, also when the contact is later in the animation. The app starts the pattern at the contact, so a wait inside the file makes the feel late.

Name the file after the event (`MessageSent.ahap`) and put the "meant to feel like" line in `Metadata.Description`.

**Done when** the pattern has its "meant to feel like" line, it is inside the limits in `pattern-limits.md`, and its rhythm is free.

## 5. Hand off

If `add-ios-haptics` sent you here, skip this note. Go back to its step 4 and wire the pattern.

If the person asked to play the pattern in the app, load `add-ios-haptics` now and do its step 4, before you write the note. Do not write a player of your own: it is easy to leave out the switch in the app's settings, and a Core Haptics pattern can play for a person who turned System Haptics off. If that skill is not installed, gate the play call with `supportsHaptics` and with a `UserDefaults` setting. A pattern that the app already plays needs no new wiring.

End your reply with a note for the person:

1. **The file**, its "meant to feel like" line, and the reason it is custom. Then one line for the style, in this form: "Style: realistic, because the coin is a 3D render with real light." The part after "because" names what you saw on screen.
2. **Tune first.** The two or three values to change first, and which way: "if it feels like one buzz, move the second tap later". Then offer to tune it by feel inside the app: the tuner in [`shared/tuner/tuner.md`](shared/tuner/tuner.md).
3. **Feel it.** Say that it needs a real iPhone, in the real flow of the app, with the sound on, because the Simulator plays no haptics.
4. **Not checked.** You did not feel anything. Say what the pattern is *meant* to feel like. Do not state how it feels as a fact.
5. **To play it.** If you wired it, name the setting that turns custom haptics off, and say that the app needs a `Toggle` for it when it has none. If you did not, offer to wire it.
6. **With a video**, also what the last lines of steps 4 and 5 in [`shared/video.md`](shared/video.md) ask for.
