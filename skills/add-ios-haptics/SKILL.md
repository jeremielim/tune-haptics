---
name: add-ios-haptics
description: Adds or changes the haptic for one named moment in an iOS app. Use for a haptic, vibration or tactile feedback on a named event ("a buzz when the payment goes through"), to change a `.sensoryFeedback` or `UIFeedbackGenerator` call, or to feel and tune a system haptic inside the app on an iPhone. For a wide scope use review-ios-haptics. For an `.ahap` file use design-haptic-pattern. iOS only.
---

# Add iOS haptics

Read [`shared/rules.md`](shared/rules.md) first.

## Is this the right skill?

| The request | Do |
| --- | --- |
| Names one moment, or a few: "a haptic when the payment goes through" | Run steps 1 to 5. |
| Picks rows from a haptic review | Run steps 2 to 5 for those rows. |
| Names a place or a wish: "this screen", "every button", "make the app feel better" | Stop. Use `review-ios-haptics`. A wide request needs a review first, because the answer is mostly removals. |
| Asks to feel, tune or polish a haptic that is already in the app, on the iPhone | Follow [`shared/tuner/tuner.md`](shared/tuner/tuner.md). Skip steps 1 to 5: the haptic is there, and the person judges it by hand. |
| Asks only for an `.ahap` file, or for a stated change to one ("make it shorter") | Use `design-haptic-pattern`. |

## 1. Give the moment a verdict

Use "Verdicts" in `rules.md`, with its two tests.

When the verdict is *none*, do not add the haptic. Say why in one line, and name the better feedback for the moment (a change on screen, a sound). If the person then asks again, add it.

When the person gives a video of the moment, follow [`shared/video.md`](shared/video.md) to find the contact.

## 2. Pick the feedback

Use "System feedback" in `rules.md`: the row for the meaning, the weight for what is on screen, the strength for how often.

A moment goes custom only for a reason in "When a moment goes custom". State the reason.

## 3. Get the custom pattern

Only for a moment marked custom. Write the `.ahap` file with the `design-haptic-pattern` skill. Then come back to step 4 to play it.

A feel that follows the finger has no `.ahap` file, because its strength comes from the drag. Go to step 4 and use "A feel that follows the finger" in `ios-apis.md`.

## 4. Wire it

Follow "Wiring" in `rules.md`. Read [`ios-apis.md`](ios-apis.md) for the code: the home, the SwiftUI and UIKit calls, and the Core Haptics player.

Before you write code, search the whole project for the same kind of event: for a "delete", each screen that deletes something. List each place that plays a haptic for it. Move all of them into the home, with the same feedback as yours, also when the request names one screen: two feels for one event teach the person nothing.

Then search the files you touched for each row of "Checks" in `rules.md`, and fix what you find.

**Done when** the moment has exactly one call site, the call site goes through the home, each place in your list plays the same feedback, and the project builds.

## 5. Hand off

End your reply with a note for the person. It has five parts:

1. **Your request.** Read the request again, and compare its feedback, its strength and its moment with what you made. When one is different: "You asked for X. I used Y, because Z. Say so if you want X." When all are the same, or the request named none: "As you asked." Always write this part: with no reason, a changed haptic looks like a mistake.
2. **Added.** A table: moment, feel, and the place in the code where it fires.
3. **Cut.** Each moment with the verdict *none*, and its reason.
4. **Feel it.** Say that these need a real iPhone, because the Simulator plays no haptics. Test in the real flow of the app, with the sound on, because a haptic alone in a test screen feels different. For a custom pattern, name the two or three values to tune first. Then offer to tune by feel inside the app with the tuner in [`shared/tuner/tuner.md`](shared/tuner/tuner.md).
5. **Not checked.** You did not feel anything. Say what a haptic is *meant* to feel like ("meant to feel like a soft knock"). Do not state how it feels as a fact.
