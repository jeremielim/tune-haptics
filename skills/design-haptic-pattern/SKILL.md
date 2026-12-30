---
name: design-haptic-pattern
description: Writes or tunes one custom Core Haptics pattern, an `.ahap` file, for an iOS app. Use when asked for an `.ahap` file, a haptic that follows a sound, an animation or a video, a signature haptic, a texture, to shorten or tune an existing `CHHapticEngine` pattern, or to feel and polish a custom pattern inside the app on an iPhone. To decide if a moment needs a haptic, or to wire one in, use add-ios-haptics. iOS only.
---

# Design a haptic pattern

One job: one custom pattern, as an `.ahap` file, and the notes to tune it.

Read [`shared/pattern-limits.md`](shared/pattern-limits.md) first. It has the limits that every step below keeps.

## 0. Does it need a custom pattern?

Read "When a moment goes custom" in [`shared/rules.md`](shared/rules.md). If the moment has none of those reasons, a system feedback is better: say which one ("System feedback" in `rules.md`), and do not write the pattern. A feel that follows the finger with a strength that changes all the time is code, not a file: use `add-ios-haptics`. A request to tune a pattern that already exists, or a call from `add-ios-haptics`, skips this step.

## 1. Name the object, its material and its style

Before any number, write one line: "This is meant to feel like ___." Fill it with a real object or action. People already know how a switch or a knock feels, so a pattern with a model is easy to read. A pattern with no model reads as a fault.

| Meant to feel like | Events | Intensity | Sharpness |
| --- | --- | --- | --- |
| A light switch, a key | 1 tap | 0.6 | 0.8 |
| A tick of a dial | 1 tap | 0.35 | 0.75 |
| A soft thud, a drop on a cushion | 1 tap | 0.7 | 0.15 |
| A stamp, a heavy door | 1 tap | 1.0 | 0.3 |
| A knock on wood | 2 taps, 0.12 s apart | 0.8, 0.8 | 0.4 |
| A heartbeat | 2 taps, 0.14 s apart | 0.9, 0.55 | 0.3 |
| A latch that closes | 2 taps, 0.16 s apart | 0.5, 1.0 | 0.6, 0.8 |
| A rise, a charge | 1 hold of 0.3 s, intensity ramps 0.2 to 0.8 | curve | 0.4 |

The one-tap rows are for textures and for game content only (see "Keep the app's patterns apart" in `pattern-limits.md`).

Then look at the thing on screen, and listen to its sound if it has one. Read [`shared/materials.md`](shared/materials.md): it turns the look, the motion, the sound or the drag into values, and bends them to the app's style. The feel must match what the person sees and hears, so a round, soft shape does not click. The table gives the rhythm and a first value. When the table and the material disagree, use the material.

**Done when** you can write one line with the object, its dials and the style: "A rubber ball that lands: soft, medium force, no ring. Stylized."

## 2. Pick a rhythm that is free

Read the app's haptic home and its `.ahap` files. List their rhythms as in "Keep the app's patterns apart" in `pattern-limits.md`. Choose a rhythm that no haptic with a different meaning uses.

## 3. With a sound or a video

With a video or a screen recording, follow [`shared/video.md`](shared/video.md) first: it gives the contact times, and says what wins when the picture and the sound do not agree. Do it before step 1 when the video is the only place that shows the thing. `video.md` then sets the taps, also for a video with no sound. Do not put the video's `sound.wav` in the pattern: it is a recording of everything that played, not a sound of the app.

The rest of this step is for a sound file with no video, or for a person who asks the haptic to follow the sound of the video.

Put one tap on each strong beat of the sound, at the same time as the beat. The feel keeps the sound's tempo. It does not trace the sound's waveform: Apple's own payment haptic is two plain taps under a longer chime.

Measure the beat times, the loudness and the pitch from the sound file ("Read the dials from the media" in `materials.md`). With no file, ask for them.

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

A hold with a ramp, for an alarm, a call or a game moment. At 0.8 s it is too long for a UI moment (limits 1 and 5). The event's own intensity is the top, and the curve scales it over time:

```json
{
  "Version": 1.0,
  "Pattern": [
    { "Event": { "Time": 0.0, "EventType": "HapticContinuous", "EventDuration": 0.8,
                 "EventParameters": [ { "ParameterID": "HapticIntensity", "ParameterValue": 0.8 },
                                      { "ParameterID": "HapticSharpness", "ParameterValue": 0.4 } ] } },
    { "ParameterCurve": { "ParameterID": "HapticIntensityControl", "Time": 0.0,
                          "ParameterCurveControlPoints": [ { "Time": 0.0, "ParameterValue": 0.2 },
                                                           { "Time": 0.15, "ParameterValue": 1.0 },
                                                           { "Time": 0.8, "ParameterValue": 0.0 } ] } }
  ]
}
```

Name the file after the event (`MessageSent.ahap`) and put the "meant to feel like" line in `Metadata.Description`.

**Done when** the pattern has its "meant to feel like" line, it is inside the limits in `pattern-limits.md`, and its rhythm is free.

## 5. Hand off

If `add-ios-haptics` sent you here, skip this note. Go back to its step 4 and wire the pattern.

If the person asked to feel or polish a pattern that is already in the app, in an `.ahap` file or in Swift code, follow [`shared/tuner/tuner.md`](shared/tuner/tuner.md) instead of writing a new one.

Else, end your reply with a note for the person:

1. **The file**, its "meant to feel like" line, and the reason it is custom. Name the style and what on screen shows it, so the person can ask for a more realistic or a more stylized one.
2. **Tune first.** The two or three values to change first, and which way: "if it feels like one buzz, move the second tap later". Then offer to tune it by feel inside the app: the tuner in [`shared/tuner/tuner.md`](shared/tuner/tuner.md) adds a pad and a timeline to the app for a while, and writes the result back into the file. It can hold several patterns at once, and the system haptics and numbers around them. A person can also open the `.ahap` file in an editor on the phone, such as hapcha.
3. **Feel it.** The Simulator plays no haptics. The pattern needs a real iPhone, in the real flow of the app, with the sound on.
4. **Not checked.** You did not feel anything. Say what the pattern is *meant* to feel like. Do not state how it feels as a fact.
5. **To play it.** If the person asked for the pattern in the app, wire it with `add-ios-haptics` (step 4). It plays the file through one player, behind a switch in the app's settings.
6. **With a video**, also what the last lines of steps 4 and 5 in [`shared/video.md`](shared/video.md) ask for.

To answer "where does this rule come from?", read [`shared/SOURCES.md`](shared/SOURCES.md).
