# Pattern limits

The limits for a custom Core Haptics pattern (an `.ahap` file, or a pattern built in Swift). `design-haptic-pattern` writes patterns inside them. `review-ios-haptics` checks patterns against them.

They are starting values, not laws. No one can feel a pattern from its numbers, so a first version stays inside the limits, and the person tunes it on a phone.

A **tap** is a `HapticTransient` event. A **hold** is a `HapticContinuous` event.

| # | Limit | Why |
| --- | --- | --- |
| 1 | The whole pattern for a UI moment is 0.5 s or less. | A UI haptic marks one event. A long one hides the next event and feels like an alarm. |
| 2 | Tap starts are 0.10 s or more apart. | The motor rings for some tens of milliseconds after each tap. Closer taps blur into one buzz, and the first of a close pair is often not felt. |
| 3 | A UI moment has 4 events at most. | Touch holds little information and people forget a feel fast. Two plain taps read better than a detailed copy of a sound. |
| 4 | Two taps in one pattern have the same intensity, or differ by 0.25 or more. | People tell about three levels of strength apart. A smaller step is work that no one feels. |
| 5 | A hold in a UI moment is 0.3 s or less. | A hold reads as a buzz. A buzz is for alarms and calls. A confirmation is a tap. |
| 6 | A hold of 0.5 s or more starts with a ramp: an intensity curve that begins at 0.3 or less and takes 0.1 s or more to reach its top. | A long buzz that starts at full strength makes a noise that people hear, and it startles. On a table, the phone rattles. |
| 7 | A feel that follows the finger (ticks or a hold) stays at 0.4 or less. A hold is silent while the finger rests, and stops when the finger lifts. | A feel that repeats adds up. It must stay under the events around it. A motor that runs under a still finger reads as a fault. |

Limits 1, 3 and 5 are for UI moments. An alarm, a call or a game moment may be longer, and limit 6 then applies. A hold that follows the finger lasts as long as the drag: only limit 7 applies.

A **celebration** ("Signature moments" in `rules.md`) may be 1.5 s long with 8 events, to go with its animation. Limits 2, 4 and 5 still apply, so it is a rhythm of taps and not a long buzz. A core task or a value moment is a UI moment, with all the limits.

## Keep the app's patterns apart

Two events with different meanings must differ in **rhythm**: the number of taps, or the gaps between them. People tell rhythms apart best. Two patterns that differ only in intensity or only in sharpness feel like the same pattern. Events with the same meaning may share a feel: two kinds of save can both use `.success`.

List the app's haptics as rhythms ("tap", "tap-tap", "tap … tap", "hold"):

- **The custom patterns** in the app.
- **The system feedbacks** in the home. Each `.impact` and `.selection` is "tap". The notification feedbacks (`.success`, `.warning`, `.error`) are short groups of taps.

A custom pattern of one tap feels almost the same as a system impact. Use the system feedback for the moment.
