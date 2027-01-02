# Haptic materials

Work in this order: read the **dials** from the media, then bend them with the **style**, then keep the result inside [`pattern-limits.md`](pattern-limits.md). The meaning wins over the look: a round, soft error badge still feels like an error.

## The four dials

| Dial | It sets | Values |
| --- | --- | --- |
| **Hardness** | Sharpness | Soft (rubber, cloth, dough): 0.1 to 0.3. Medium (wood, plastic): 0.4 to 0.6. Hard (glass, steel): 0.7 to 0.9. |
| **Force** | Intensity | The weight sets the range: light 0.3 to 0.5, medium 0.5 to 0.8, heavy 0.7 to 1.0. The speed at the hit picks the value in the range. A pattern with two or more strengths takes its values from limit 4 in `pattern-limits.md`. |
| **Ring** | A short hold that fades after the tap | None for wood, rubber and cloth. 0.1 to 0.3 s for metal and glass, starting at half the tap's intensity or less. |
| **Roughness** | Ticks while something slides | Smooth: no ticks. Rough: many ticks, with uneven gaps. A single hit has no roughness, so leave this dial out of it. |

Shape moves the hardness: about 0.2 down for a round or thick shape, about 0.2 up for a pointed or thin one. Weight moves it too: a heavy hard thing (a safe door) is duller than a light one (a key).

A ring is a hold at the same `Time` as its tap, with a curve that fades it:

```json
{
  "Version": 1.0,
  "Pattern": [
    { "Event": { "Time": 0.0, "EventType": "HapticTransient",
                 "EventParameters": [ { "ParameterID": "HapticIntensity", "ParameterValue": 0.9 },
                                      { "ParameterID": "HapticSharpness", "ParameterValue": 0.8 } ] } },
    { "Event": { "Time": 0.0, "EventType": "HapticContinuous", "EventDuration": 0.25,
                 "EventParameters": [ { "ParameterID": "HapticIntensity", "ParameterValue": 0.4 },
                                      { "ParameterID": "HapticSharpness", "ParameterValue": 0.8 } ] } },
    { "ParameterCurve": { "ParameterID": "HapticIntensityControl", "Time": 0.0,
                          "ParameterCurveControlPoints": [ { "Time": 0.0, "ParameterValue": 1.0 },
                                                           { "Time": 0.25, "ParameterValue": 0.0 } ] } }
  ]
}
```

A curve scales every event in the pattern, not only its hold. When another hit follows, add a point that is back at 1.0 before that hit.

## Read the dials from the media

| Media | Hardness from | Force from | Timing from |
| --- | --- | --- | --- |
| A still image, or UI | Shape and material | Size | One tap, at contact. One tap with no ring is a system impact, not a custom pattern ("Keep the app's patterns apart" in [`pattern-limits.md`](pattern-limits.md)). |
| An animation or a video | Shape and material | Size, and the speed at the hit | The frames of contact. A bounce is one tap for each contact that fits the limits, each one weaker and sooner than the last. |
| A sound | Where most of its energy is: low (a bass, a thump) is soft, high (a click, a bell) is hard | How loud each hit is, next to the loudest hit | The start of each hit |
| A drag | The surface under the finger | The finger's speed, or how far it pulls | The distance moved |

- **Pitch does not set force.** A quiet bass note is soft and weak. A loud bell is hard and strong. People hear deep bass as quieter than its level, so a bass hit may go one level up.
- **A slow start is a hold, not a tap.** A swell that has no clear hit becomes a hold with a ramp.
- **Measure a sound file, do not guess from its name.** A file with the name "chime" can start with a thump. Run the script next to this file, and take the hardness and the force of each hit from its own line:

  ```sh
  python3 measure-sound.py <sound file>
  ```

  Two hits with a different pitch get a different sharpness. A hit with "(swell)" is a hold. When the script cannot read the file, ask the person.
- **Picture and sound together:** take the timing and the hardness from the sound, and the size from the picture. When they do not agree, use "Picture, sound and code" in [`video.md`](video.md).

## Style

Take the style from the person's words first, then from the art of the thing that moves.

| Style | You see | Do |
| --- | --- | --- |
| **Realistic** | Photos, 3D, real light and shadow, motion that obeys gravity | Use every dial that the object has, ring too. Keep the timing of the real thing: a bounce gets quicker and weaker. |
| **Stylized** | Flat shapes, outlines, characters, squash and stretch, overshoot | Keep the one or two dials that make the thing itself, and push each about 0.2 away from the middle: soft gets softer, hard gets harder. Drop the ring and other small detail. Make the rhythm clean and even. A wind-up in the animation can get one light tap before the hit. |
| **Minimal** | Plain UI, small and quick motion | For a moment with one hit, use the system feedback. For a rhythm, use two taps of the same intensity, with values from 0.4 to 0.6 and no ring. |

- **One style for each app.** Read the `Metadata.Description` of the `.ahap` files that the app has, and keep their style. Real objects inside a stylized app (a photo that the person took) stay in the app's style.
- **Style bends the dials, not the meaning.** A stylized success and a realistic success have the same rhythm.
- **Say the style.** Put it in `Metadata.Description`: "Meant to feel like a rubber ball that lands. Stylized."
