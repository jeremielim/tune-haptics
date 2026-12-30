---
name: add-ios-haptics
description: Adds or changes the haptic for one named moment in an iOS app. Use for a haptic, vibration or tactile feedback on a named event ("when the upload finishes"), or to change a `.sensoryFeedback` or `UIFeedbackGenerator` call. For a wide scope use review-ios-haptics. For an `.ahap` file use design-haptic-pattern. iOS only.
---

# Add iOS haptics

One job: one moment gets the right haptic, or none, in working code.

Read [`shared/rules.md`](shared/rules.md) first. It defines a **moment** and a **site**, and it has the rules that the steps below name.

## Is this the right skill?

| The request | Do |
| --- | --- |
| Names one moment, or a few: "a haptic when the payment goes through" | Run steps 1 to 5. |
| Picks rows from a haptic review | Run steps 2 to 5 for those rows. |
| Names a place or a wish: "this screen", "every button", "make the app feel better" | Stop. Use `review-ios-haptics`. A wide request needs a review first, because the answer is mostly removals. |
| Asks only for an `.ahap` file, or to tune one | Use `design-haptic-pattern`. |

## 1. Give the moment a verdict

Use "Verdicts" in `rules.md`, with its two tests. The default verdict is *none*.

When the verdict is *none*, do not add the haptic. Say why in one line, and name the better feedback for the moment (a change on screen, a sound). If the person then asks again, add it.

When the person gives a video of the moment, follow [`shared/video.md`](shared/video.md) to find the contact.

**Done when** the moment has a verdict and a one-line reason.

## 2. Pick the feedback

Use "System feedback" in `rules.md`: the row for the meaning, the weight for what is on screen, the strength for how often.

A moment goes custom only for a reason in "When a moment goes custom". State the reason.

**Done when** the moment has one row from the tables, or is marked custom with its reason.

## 3. Get the custom pattern

Only for a moment marked custom. Write the `.ahap` file with the `design-haptic-pattern` skill. Then come back to step 4 to play it.

A feel that follows the finger has no `.ahap` file, because its strength comes from the drag. Go to step 4 and use "A feel that follows the finger" in `ios-apis.md`.

## 4. Wire it

Follow "Wiring" in `rules.md`. Read [`ios-apis.md`](ios-apis.md) for the code: the home, the SwiftUI and UIKit calls, and the Core Haptics player.

Then search the files you touched for each row of "Checks" in `rules.md`, and fix what you find.

**Done when** the moment has exactly one call site, the call site goes through the home, and the project builds. Run the build if you can.

## 5. Hand off

End your reply with a note for the person. It has four parts:

1. **Added.** A table: moment, feel, and the place in the code where it fires.
2. **Cut.** Each moment with the verdict *none*, and its reason.
3. **Feel it.** Say that the Simulator plays no haptics and that these need a real iPhone. Tell the person to test early, in the real flow of the app, with the sound on and the screen in view, because a haptic alone in a test screen feels different. For a custom pattern, name the two or three values to tune first. Then offer to tune by feel inside the app with the tuner in [`shared/tuner/tuner.md`](shared/tuner/tuner.md). It covers a custom pattern, a system haptic (the person picks which one, and how strong) and the numbers behind a haptic (a gap, a delay), for several haptics at once. If the person asks to feel, tune or polish a haptic that is already in the app, follow that file.
4. **Not checked.** You did not feel anything. Say what a haptic is *meant* to feel like ("meant to feel like a soft knock"). Do not state how it feels as a fact.

To answer "where does this rule come from?", read [`shared/SOURCES.md`](shared/SOURCES.md).
