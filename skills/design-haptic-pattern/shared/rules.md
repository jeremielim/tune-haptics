# iOS haptic rules

The rules that the three haptic skills share: `review-ios-haptics`, `add-ios-haptics` and `design-haptic-pattern`. Each skill says which sections to read.

You cannot feel. A hand on a real iPhone is the only judge of a haptic. Your job is a restrained, correct first version, and a report that tells the person what to feel and what to tune.

A **moment** is one event in the app that a person causes or waits for. A **site** is one place in the code that plays a haptic.

## A preference is not a finding

- A project convention that is deliberate and the same everywhere is a preference: all confirmations use `.impact(weight: .light)`, or the app plays no haptics at all. The same event with two feels is a finding.
- A custom pattern that the person tuned on a phone and keeps on purpose is a preference, even when it is outside the limits in [`pattern-limits.md`](pattern-limits.md).
- A product whose point is the feel (a game, an instrument, a haptic tool) plays more haptics and longer ones in its content. The limits for UI moments apply to its menus and buttons, not to its content.

## Prefer the cheaper fix

When more than one fix works, take the first that does:

1. **Remove** the haptic.
2. **Use the system feedback** in place of a custom pattern.
3. **Reuse** an event that the home already has.
4. **Correct the value**: the weight, the intensity, the time it fires.
5. **Add** a site or a custom pattern.

## Verdicts

Give each moment a **verdict** from this table. The default verdict is *none*: a haptic must earn its place, because each extra one makes all the others mean less, and people who get too many turn haptics off for the whole phone.

| Moment | Verdict | Why |
| --- | --- | --- |
| The outcome of a task the person started and waits for: payment, save, upload, sign-in | Haptic | It is news. The person may not look at the screen. |
| A value moves in steps under the finger: a custom dial, a snap to a grid, a reorder slot | Haptic | The hand confirms each step, so the eye is free. |
| A gesture crosses a line or lands: a drag drops, a card snaps to a slot, a custom swipe commits | Haptic | Real objects click when they meet. The screen has no other way to say it. |
| A control that the app draws turns on or off: a like, a favorite, a checkbox, a switch | Haptic | A state changed under the finger. The system `Toggle` ticks here, so a drawn one feels dead without it. A like or a favorite plays when it turns on, and not when it turns off. |
| A long press is recognized and starts something: it picks up an item, or opens a menu that the app draws | Haptic | The finger does not move, so only the feel says that the press was long enough. |
| A hold to confirm is complete: the ring closes, the bar is full | Haptic | It tells the finger that it can let go. Play it when the hold completes. The touch-down and a hold that stops early get none. |
| A standard control: `Toggle`, wheel `Picker`, `DatePicker` wheels, `.refreshable`, a context menu, a full-swipe action, the keyboard | None | The system plays its own haptic. A second one makes a double tap. |
| A plain button tap (it starts something, and has no on or off state), a navigation push or pop, a tab change, a sheet that opens | None | iOS plays none here. It happens hundreds of times a day, so it becomes noise. |
| A thing that happens with no cause from the person: content loads, a banner shows, a timer ticks, a decoration animates | None | The hand cannot link the feel to a cause, so it reads as a fault. |
| A screen that records with the camera or the microphone | None while it records | The motor shakes the lens and gets into the sound. iOS mutes haptics during audio capture by default. |

Then apply two tests to each "Haptic" verdict:

- **The 100th time.** Picture the 100th time today. If the haptic is noise by then, the verdict is *none*.
- **One per event.** One event gets one haptic at most. When one action plays two haptics close together (a tap and then its result), keep the one that carries the outcome. A drag that crosses many steps gets one tick for each step: each step is its own event.

## System feedback

A system feedback is the first choice for every kept moment. People know these feels from the rest of iOS, they need no tuning, and they follow the person's system setting. Use each one only for its meaning: `.success` for a tap that only selects a thing teaches people that success means nothing.

| The moment is | SwiftUI `SensoryFeedback` | UIKit |
| --- | --- | --- |
| A task finished well | `.success` | `UINotificationFeedbackGenerator` `.success` |
| A task finished, and one thing needs attention | `.warning` | `.warning` |
| A task failed | `.error` | `.error` |
| A value moved one step | `.selection` | `UISelectionFeedbackGenerator` |
| Two things met, landed or snapped | `.impact(weight:)` or `.impact(flexibility:)` | `UIImpactFeedbackGenerator(style:)` |
| A control that the app draws turned on or off | `.impact(weight: .light)` | `UIImpactFeedbackGenerator(style: .light)` |
| A long press was recognized | `.impact(weight: .medium)` | `UIImpactFeedbackGenerator(style: .medium)` |
| A hold to confirm is complete | The outcome's row when the result shows at once. Else `.impact(weight: .medium)`, and the outcome's row when the result shows. | The same |
| A dragged item lined up with a guide | `.alignment` | `UICanvasFeedbackGenerator` `alignmentOccurred(at:)` (iOS 17.5) |
| A drawn path closed | `.pathComplete` (iOS 17.5) | `UICanvasFeedbackGenerator` `pathCompleted(at:)` (iOS 17.5) |

Choose the impact from what is on screen, so the feel matches the look:

- **Weight by size.** A chip, a checkbox or a slider thumb is `.light`. A card, a row or a sheet is `.medium`. A full-screen change or a destructive commit is `.heavy`.
- **Flexibility by material.** A hard thing that clicks is `.rigid`. A soft thing that bounces is `.soft`.

Set strength by how often the moment happens, so that rare events stay special:

| How often | Use |
| --- | --- |
| Many times a minute | `.selection`, or `.impact(weight: .light, intensity:)` at 0.6 or less |
| A few times a session | `.impact` at `.light` or `.medium` |
| Rare and important | `.success`, `.warning`, `.error`, or `.impact(weight: .heavy)` |

A failure feels stronger than a success, and a press feels stronger than a release. Keep those orders when you choose.

`.start`, `.stop`, `.increase`, `.decrease` and `.levelChange` compile for iOS and play nothing on iPhone. Use the rows above.

### When a moment goes custom

A moment gets a custom Core Haptics pattern only for one of these reasons. State the reason.

- It has its own sound or animation with a rhythm, and one system feedback cannot follow that rhythm.
- It is a **signature moment** (below), and the person said yes to a custom haptic for it.
- It follows the finger, and its strength changes all the time: a stretch, a scrape, a pull on a bow. Ticks that follow the finger are steps, so try `.impact(weight: .light, intensity: 0.4)` first.

### Signature moments

A signature moment is where the product has a feel of its own. It is one of these three kinds:

| Kind | The moment | Examples |
| --- | --- | --- |
| **Core task** | The most important task that people open the app to do, when it succeeds | A ride is booked. A workout is logged. |
| **Value** | The thing that only this product does, when the person sees it work | A song is recognized. A sketch turns into a 3D model. |
| **Celebration** | A big, rare result that the person worked for | A yearly goal is reached. A level is won. A streak gets to 100 days. |

It must also pass each of these tests:

- **Evidence.** Name the kind, and the line that shows it: the README, the onboarding, the App Store text, or the person's own words about what the app is for. "It is important" is not evidence. A save, a sign-in or a settings change is a signature moment only when it is what the app is for.
- **Rare.** It happens a few times a session at most. A core task that happens more often (a message sent in a chat app) keeps its system feedback.
- **One pattern for each kind.** An app has three signature patterns at most. All celebrations share one.

A signature feel is a brand choice, so the person makes it. When they did not ask for a custom haptic, wire the system feedback, and offer the custom one in one line of your report or hand-off. When they asked for one and the moment fails a test, say which test, and use the system feedback.

## Wiring

- **One home.** Put every haptic in one file, as an enum of app events: `Haptic.uploadFinished`, not `.success` at the call site. The same event then feels the same on every screen, and the person tunes one line. If the project has such a file, extend it. If other call sites play feedback directly for the same kind of event as yours (a second "save", a second "delete"), move them into the home too, so the event has one feel. Name the remaining direct call sites in the hand-off.
- **Fire at contact.** The haptic plays on the frame where the thing happens on screen: the mark lands, the tile meets its slot, the result shows. A haptic at touch-down for an outcome that shows 0.4 s later breaks the link between cause and feel. For a network result, fire when the result is drawn.
- **Prepare in UIKit.** Call `prepare()` when the interaction starts (touch-down, drag start), and play at contact. The motor needs time to wake. Without it the feel comes late.
- **Sound and feel land together.** When the moment has a sound, start both in the same call. For a custom pattern, put the sound in the pattern as an `AudioCustom` event so one engine times both. People notice a gap from about 50 ms.
- **A visible twin.** Every haptic has a change on screen that says the same thing: a check mark, a color, a line of text. An iPad has no haptic motor (only an Apple Pencil Pro plays some), and some people turn haptics off. A sound can also be the twin, but silent mode mutes it, so a change on screen is the safer choice.
- **A switch for custom patterns.** System feedback follows the System Haptics setting. Do not assume a Core Haptics pattern does. Gate custom patterns with a setting in the app.

## Checks

Search the scope for each row. When you add or change code, fix what you find in the code you touched. In a review, each hit is a finding.

| Detection | Fix |
| --- | --- |
| A generator made and fired in one expression: `UIImpactFeedbackGenerator(style: .medium).impactOccurred()` | Keep one generator. Call `prepare()` when the interaction starts. |
| `.sensoryFeedback` whose trigger is the binding of a `Toggle`, a wheel `Picker` or a wheel `DatePicker` | Remove it. The control plays its own haptic. For a control not in the verdict table, do not remove: say it is not verified. |
| `.start`, `.stop`, `.increase`, `.decrease` or `.levelChange` | It plays nothing on iPhone. Pick a row from "System feedback". |
| `AudioServicesPlaySystemSound` with `kSystemSoundID_Vibrate` or a number | Replace it with the system feedback for the moment's meaning. |
| A haptic call in a button's action, before an `await` | Move it to the place where the result is drawn. |
| `.success`, `.warning` or `.error` on a trigger that is not the outcome of a task | Use `.selection` or `.impact`, or remove it. |
| A feedback kind named in more than one file | Move the sites into the home. |
| `CHHapticEngine(` in a file with no `supportsHaptics` | Use a player that checks `supportsHaptics` first. |
| A haptic that follows the finger and stops only in `onEnded` | A canceled gesture never calls `onEnded`, and the motor runs on. Stop from a `@GestureState` that resets, or from `.cancelled` in UIKit. |
| `setAllowHapticsAndSystemSoundsDuringRecording(true)` | Remove it, unless the person asked for haptics in the recording. |
| An `.ahap` file or a Swift pattern for a UI moment | Check it against [`pattern-limits.md`](pattern-limits.md). |

To answer "where does this rule come from?", read [`SOURCES.md`](SOURCES.md).
