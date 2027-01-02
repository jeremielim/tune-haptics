# Where the rules come from

Read this to answer "why?" or "who says so?". It is not needed to do the work.

The rules come from the haptic guides of Apple, Google and Meta, read in full on 2026-11-30. A rule that two or more of them state is marked **shared**.

| Rule | Source |
| --- | --- |
| A haptic must earn its place. Only when it helps. | **Shared.** Apple WWDC 2019 and 2021 ("utility"), Apple HIG ("Avoid overusing haptics"), Android ("less is more"), Meta ("Less is more"). |
| The 100th time test. | Apple WWDC 2019: imagine the first use, then 100 more. |
| Make the cause clear. Fire at contact. | **Shared.** Apple WWDC 2019 and 2021 ("causality"), Meta ("Relate to action"). |
| The feel matches the look and the sound: weight by size, flexibility by material. | **Shared.** Apple WWDC 2019 and 2021 ("harmony"), Apple HIG, Android, Meta. |
| System feedback first, each one for its meaning. | **Shared.** Apple HIG, Android ("Prioritize predefined haptic constants"), Meta ("Consistency and standards"). |
| Same event, same feel. One home. | **Shared.** Apple HIG ("Use haptics consistently"), Android ("Be consistent"), Meta. The one-file home is the skills' way to make it hold. |
| A haptic for a drawn switch, a long press and a completed hold. | Android `HapticFeedbackConstants` has one for each: `TOGGLE_ON` and `TOGGLE_OFF`, `LONG_PRESS`, `CONFIRM`. Apple HIG says that standard toggles play a system haptic. A like is the skills' own choice: no guide names it. |
| Signature moments: the three kinds and the tests. | The skills' own definition. Apple HIG only says that apps that are not games "might also use custom haptics to provide a richer, more delightful experience". |
| Materials: four dials, read from the look, the motion and the sound. | The idea that feel, look and sound agree is **shared** (see the row on weight and material). The dials, and the link to materials in 3D graphics, are the skills' own. |
| Style: realistic, stylized, minimal. | The skills' own. No guide names it. |
| Video: the picture decides if, the sound decides when. | The skills' own. It follows from "make the cause clear" and "sound and feel land together". |
| Strength by how often. A failure is stronger than a success. A press is stronger than a release. | Android ("Correlate event importance and frequency with strength"), Android Open Source Project haptics UX design, Meta. |
| A tap for a confirmation. A buzz for alarms and calls. | Android ("Favor rich and clear haptics over buzzy haptics"), Apple HIG ("prefer playing short haptics that complement discrete events"). |
| Sound and feel land together. Same tempo, not the same waveform. | **Shared.** Android, Apple WWDC 2019 (the payment example) and 2021, Meta ("Play in sync"). |
| Name the real object first. | **Shared.** Apple WWDC 2019, Android (model a mechanical button), Meta ("Real-world metaphors"). |
| Quiet gaps. The first of two close taps is often not felt. | Meta ("Use whitespace"), Apple WWDC 2019. |
| Simple patterns that are easy to tell apart. | Meta ("Short haptic memory", "Limited information transferral"), Apple WWDC 2019. |
| A long hold starts with a ramp. A long buzz makes a noise and rattles on a table. | Android Open Source Project ("Avoid audible noise from long vibration"). |
| A texture stays light. | Android Open Source Project (textures "must be subtle"). |
| How to change a hold while it plays: intensity control multiplies (0 to 1), sharpness control adds (-1 to 1). | Apple, "Updating continuous and transient haptic parameters in real time". |
| A visible twin (or a sound). A switch for custom patterns. | **Shared.** Apple HIG ("Make haptics optional"), Material Design, Meta ("Give users a choice"). |
| None while the app records. | Apple HIG ("playing haptics might impact other user experiences"), Apple `AVAudioSession` documentation. |
| Feel it on a real iPhone, early, in the real flow, with the sound and the screen. | **Shared.** Apple WWDC 2019 and 2021, Android, Meta. |
| Which standard controls play their own haptic. | Observed behavior of iOS. Not from a guide. Check on a phone if a control is not in the list. |

## Numbers

The guides give almost no numbers. These are the skills' own starting values. A person must tune them on a phone.

| Number | Where it comes from |
| --- | --- |
| Tap starts 0.10 s or more apart | Android says a key click is 10 to 20 ms and the motor can ring 20 to 50 ms more. 0.10 s leaves room for both. |
| People notice a gap between sound and feel from about 50 ms | Studies of sound and touch timing report about 50 to 100 ms, on hardware that is not an iPhone. Read only as summaries. |
| Three intensities (0.4, 0.7, 1.0), or steps of 0.25 or more; rhythm first | Studies of vibration patterns ("tactons") report that people tell about 3 levels of strength apart on a phone, and tell rhythms apart best. Read only as summaries. |
| 0.5 s, 0.3 s, 4 events, the ramp values (`pattern-limits.md`) | The skills' defaults, set so the system-like patterns in hapcha's own templates pass. |
| A celebration of 1.5 s and 8 events at most | The skills' own starting values. |
| 0.05 s between a sound and its contact (`video.md`) | The same studies as the gap of about 50 ms between sound and feel. |
| All values in `materials.md`, and the pitch limits in `measure-sound.py` (250 Hz, 1500 Hz) | The skills' own starting values. Not measured on a phone. |
| The "meant to feel like" table (`design-haptic-pattern`) | The skills' defaults. The values for the system feedbacks are hapcha's approximations, not Apple's numbers. |

## Links

- Apple HIG, Playing haptics: https://developer.apple.com/design/human-interface-guidelines/playing-haptics
- Apple WWDC 2019, Designing audio-haptic experiences: https://developer.apple.com/videos/play/wwdc2019/810
- Apple WWDC 2021, Practice audio haptic design: https://developer.apple.com/videos/play/wwdc2021/10278
- Apple, `SensoryFeedback`: https://developer.apple.com/documentation/swiftui/sensoryfeedback
- Apple, Updating continuous and transient haptic parameters in real time: https://developer.apple.com/documentation/corehaptics/updating-continuous-and-transient-haptic-parameters-in-real-time
- Android, `HapticFeedbackConstants`: https://developer.android.com/reference/android/view/HapticFeedbackConstants
- Android, Haptics design principles: https://developer.android.com/develop/ui/views/haptics/haptics-principles
- Android Open Source Project, Haptics UX design: https://source.android.com/docs/core/interaction/haptics/haptics-ux-design
- Meta, Haptics best practices: https://developers.meta.com/horizon/design/haptics-best-practices/
- Meta, Haptics design guidelines: https://developers.meta.com/horizon/documentation/unity/unity-haptics-design-guidelines/
