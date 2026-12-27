# Feel it in the app: the tuner

The person feels and polishes haptics inside their own app, on their iPhone. You add one temporary file. They change the haptics in a sheet over the app and feel each change in place. They tap **Save**. You wait for that, copy the values off the iPhone and write them back into the code. When they finish, you remove the tuner.

The tuner holds three kinds of thing, and it can hold several of each at once:

| Kind | In the app's code | In the tuner |
| --- | --- | --- |
| **Custom pattern** | An `.ahap` file, `CHHapticEvent` values in Swift, or a dictionary for `CHHapticPattern(dictionary:)` | **Pad** (record a take) and **Timeline** (drag the marks) |
| **System haptic** | `.sensoryFeedback(…)`, or a `UIImpactFeedbackGenerator`, `UINotificationFeedbackGenerator` or `UISelectionFeedbackGenerator` call | A row with the nine system haptics, and a Strength slider for an impact |
| **Number** | A constant that changes how a haptic lands: a gap between ticks, a delay, an intensity | A slider in the sheet of the haptic it belongs to |

## When to offer it

Offer it in the hand-off when the person asks to feel, tune or polish a haptic, new or already in the app, or when you wrote a custom pattern. Do not add it without a yes: it adds a file and changes the app's root view.

It needs:

- A real iPhone that runs the app from Xcode. The Simulator plays no haptics.
- An iOS 17 or later deployment target. Check it before you copy the file: the tuner uses iOS 17 APIs (`sensoryFeedback`, `@Observable`), so it does not compile in an app that supports iOS 16. Say so and stop.
- A SwiftUI app: an `App` struct with a root view, in an iOS app target. The tuner has no place in an app with no SwiftUI root, in an app extension, or in a watchOS or macOS target. Say so and stop.
- Code in the app target. If the haptic's home is in a Swift package, the package can't see the tuner file. Put the tuner's lines at the call in the app target, or say so and stop.
- One place where the app plays each haptic: the home from `add-ios-haptics` (`ios-apis.md`), or one function or one modifier. If the app plays the same haptic from several places, move them into one first ("One home" in [`rules.md`](../rules.md)).
- Fixed values. If the code computes a pattern while the app runs (a loop over data, a random value), the tuner can't hold the pattern. Look for the numbers behind it (the gap, the count, the intensity): those can be **numbers** in the tuner. If there is nothing fixed to tune, say so and stop.

## 1. Add the tuner

1. Copy [`TuneHaptics.swift`](TuneHaptics.swift) into the app target. Do not change it, except for the block between `// tune-haptics:start` and `// tune-haptics:end`.
2. Replace the three lists in that block with the app's own. Leave a list empty (`[:]` or `[]`) when the app has nothing of that kind. Use each name once across the three lists. Name an entry after the thing in the code: the `.ahap` file without `.ahap` (`"MessageSent"`), the home's case or function (`"dotLands"`), the constant (`"landGap"`).

   **`start`: custom patterns.**

   | In the pattern | In the tuner |
   | --- | --- |
   | `HapticTransient` event, or `CHHapticEvent(eventType: .hapticTransient, …)` | `.tap(at: time, intensity:, sharpness:)` |
   | `HapticContinuous` event, or `CHHapticEvent(eventType: .hapticContinuous, …)` | `.hold(at: time, duration:, intensity:, sharpness:)` |
   | `Time` or `relativeTime:` | `at:` |
   | `EventDuration` or `duration:` | `duration:` |
   | A value the event does not set | intensity 1.0, sharpness 0.5 |

   If a number comes from a named constant (`let knockTime = 0.12`), use its value, and remember the name for step 4. The tuner shows taps and holds only. Parameter curves (`ParameterCurve`, `CHHapticParameterCurve`), dynamic parameters and sound events (`AudioCustom`, `.audioCustom`) stay where they are. They do not play while the tuner plays the pattern, so the person feels the taps and holds alone. Say so to the person if the pattern has any. If a hold has a curve on it, say that its feel changes when the curve comes back, before they tune it.

   **`system`: system haptics.** Write the one the code has now.

   | In the code | In the tuner |
   | --- | --- |
   | `.success`, `.warning`, `.error`, or `notificationOccurred(.success)` … | `.success`, `.warning`, `.error` |
   | `.selection`, or `selectionChanged()` | `.selection` |
   | `.impact`, `.impact(weight: .light)`, or `UIImpactFeedbackGenerator(style: .light)` (also `.medium`, `.heavy`) | `.impact(.light)`, `.impact(.medium)`, `.impact(.heavy)`. Plain `.impact` is `.impact(.medium)`. |
   | `.impact(flexibility: .soft)`, or `UIImpactFeedbackGenerator(style: .soft)` (also `.rigid`) | `.impact(.soft)`, `.impact(.rigid)` |
   | An `intensity:` on any of the impacts | `.impact(.light, intensity: 0.5)` |

   The tuner has these nine only. Start `.impact(flexibility: .solid)` as `.impact(.rigid)`, and say so. Leave out a haptic the tuner does not have (`.alignment`, `.pathComplete`), and say so.

   **`numbers`: numbers.** `TunerNumber("landGap", 0.1, in: 0.02...0.4)`: the name, the value the code has now, and a range for the slider. Pick a range the person can explore, about a quarter to four times the value, inside what the code accepts (0 to 1 for an intensity).

   Give four more things, so the slider makes sense to the person:

   ```swift
   TunerNumber("landGap", 0.1, in: 0.02...0.4, title: "Time between ticks", unit: "s",
               under: "dotLands", order: ["dotLands", "dotLands", "dotLands", "sent"])
   ```

   | Argument | What to write |
   | --- | --- |
   | `title:` | What the number does, in two to four plain words. Not the name in the code. |
   | `unit:` | The unit of the value, such as `"s"`. Leave it out when there is none. |
   | `under:` | The name of the haptic it belongs to. The slider is in that haptic's sheet. Leave it out and the slider is in every sheet. |
   | `order:` | Only for a time between haptics: what the app plays, in order. The sheet draws it with the number between each two. |

   The tuner holds a `Double`. For a whole number, give a step of 1 and convert where the code reads it: `TunerNumber("dotCount", 3, in: 1...8, step: 1)` and `Int(TuneHaptics.number("dotCount", 3))`. For a `Duration`: `.seconds(TuneHaptics.number("landGap", 0.1))`.

3. Show the app's own button in the tuner. Add a file `TuneHapticsButtons.swift` to the app target. For each haptic it returns the real button, as the app draws it:

   ```swift
   #if DEBUG // tune-haptics
   import SwiftUI

   struct TuneHapticsButtons: View {
       let name: String
       @State private var post = Post.samples[0]

       var body: some View {
           switch name {
           case "like": LikeButton(post: $post)
           case "dotLands": SendButton()
           default: EmptyView()
           }
       }
   }
   #endif // tune-haptics
   ```

   - Write it as you write a `#Preview`: sample data, and mock services where the button needs one. The button is live in the tuner, and the person taps it many times. A tap must not send, buy, delete or save anything real.
   - The button must play its haptic the way the app does, through the lines of step 4.
   - If the button is inline in a bigger view, move it into its own small `View` first. Change nothing else in that view. This stays in the app after the tuner goes, so say so in the hand-off.
   - Return `EmptyView()` for a haptic with no button (a sync that finishes, a drag), or when the button can't work with sample data. The tuner shows the haptic's graph there.

   Then add it to the root view in the `App` struct:

   ```swift
   #if DEBUG // tune-haptics
   .tuneHaptics { TuneHapticsButtons(name: $0) }
   #endif // tune-haptics
   ```

   A sheet or a full-screen cover hides the tuner. If the moment happens inside one, add `.tuneHaptics()` to that sheet's content too, with no buttons: it shows the ones from the root.
4. Where the app plays each haptic or reads each number, let the tuner go first in Debug builds. Put `// tune-haptics` on every `#if`, `#else` and `#endif` line you add, exactly as below. Step 5 searches for it. The calls work from any thread and from inside an actor, also in an app with the main actor as its default isolation.

   **Custom pattern.** In the player's `play(_ name:)` after its guards, or at the top of the function that builds and plays the pattern:

   ```swift
   #if DEBUG // tune-haptics
   if TuneHaptics.play(name) { return }
   #endif // tune-haptics
   ```

   **System haptic, UIKit or a home function.** At the top of the function that plays it:

   ```swift
   #if DEBUG // tune-haptics
   if TuneHaptics.playSystem("dotLands") { return }
   #endif // tune-haptics
   ```

   **System haptic, SwiftUI modifier with a plain trigger.** Keep the app's own line in the `#else`:

   ```swift
   #if DEBUG // tune-haptics
   .tuneHapticsFeedback("bookmark", .selection, trigger: isSaved)
   #else // tune-haptics
   .sensoryFeedback(.selection, trigger: isSaved)
   #endif // tune-haptics
   ```

   **System haptic, SwiftUI modifier with a condition or a closure.** Use the closure form, keep the app's condition, and ask the tuner inside the closure:

   ```swift
   .sensoryFeedback(trigger: isSaved) { _, isSaved in
       guard isSaved else { return nil } // the app's own condition
       #if DEBUG // tune-haptics
       return TuneHaptics.feedback("bookmark") ?? .selection
       #else // tune-haptics
       return .selection
       #endif // tune-haptics
   }
   ```

   Call `TuneHaptics.feedback` only inside that closure. Do not pass it as the first argument (`.sensoryFeedback(TuneHaptics.feedback(…) ?? .selection, trigger:)`): the view then asks the tuner each time it draws, and the tuner shows a haptic that did not play.

   **Number.** Where the code reads the constant:

   ```swift
   #if DEBUG // tune-haptics
   static var landGap: Double { TuneHaptics.number("landGap", 0.1) }
   #else // tune-haptics
   static let landGap = 0.1
   #endif // tune-haptics
   ```

   The code must read the number each time it uses it. A value copied once at launch, or into an animation that is already running, does not change.

   A name that is not in the block returns false (or nil, or the fallback), so everything else plays as before.
5. Build.

## 2. Tell the person how to use it

1. Run the app on the iPhone from Xcode, and do the moment. It plays the haptic.
2. Tap the pill at the bottom to open the tuner. It shows the haptic the app played last. Tap the name at the top to change to another haptic. A dot marks each one with a change that is not saved.
3. Tap your own button at the top of the sheet to feel the haptic where it happens.
4. **Pad** (custom pattern): touch to feel. Up is stronger, right is crisper. Keep the finger down for a hold. The red button records: it counts 3 · 2 · 1, then takes the rhythm. It stops 1.5 s after the last touch. The arrow next to it brings the old pattern back.
5. **Timeline** (custom pattern): drag a mark. Up and down is the value, left and right is the time. Drag the end of a hold to change its length. Double-tap Strength to add a tap. **Delete** removes the picked mark, and the arrow next to Play brings it back.
6. A system haptic has a row to pick from. Tap one to feel it. An impact also has a Strength slider.
7. A number has a slider under its haptic. Drag it, then do the moment again.
8. Tap **Save** when a haptic feels right. Save keeps the haptic on the screen and the numbers under it, and the sheet stays open. I get it from the iPhone and write it into your code: there is nothing to type.
9. Say **done** when you have no more haptics to tune.

The tuner keeps each change, also with no Save, so a stop or a new build from Xcode does not lose the tuning.

Tell the person only the parts their haptics have.

## 3. Wait for Save

1. Find the app's bundle ID in the project.
2. Right after the hand-off in step 2, run [`pull-values.sh`](pull-values.sh) with `WAIT`. It looks every 3 s, and stops as soon as the person taps Save. Then it writes `tune-haptics.json` in the current folder and prints it:

   ```sh
   WAIT=540 sh <this skill>/shared/tuner/pull-values.sh com.example.app
   ```

   Run it in the background if you can, so the person can still talk to you. Keep `WAIT` below your own limit for one command.

   It reads each iPhone Xcode has paired with, by cable or Wi-Fi, through `xcrun devicectl device copy from`. If it knows an iPhone and can't reach it, or can't get the list of iPhones, it does not read a Simulator in its place.
3. Read the lines it prints after the file:
   - "Saved since AFTER, write only these": the names to write back in step 4. A name with "(the start value)" went back to the start: put the start value back.
   - "Changed and saved": every saved name, also the ones you wrote back before. Do not write those again: the person can have changed the code since. With no "Saved since" line, this is your first pull, and these are the names to write back.
   - "Changed and NOT saved": the person still works on these. Do not write them.
   - "AFTER=…": the time of this Save. Copy it with its parts of a second.
   - "Xcode knows more iPhones": the script took the newest Save. If an iPhone in this list is the one the person tunes on, ask, and run it with that `DEVICE`.
4. Write the values back (step 4). Tell the person in one line what you wrote, and that they can tune the next one.
5. Wait again, with that time, so a Save made while you worked is not missed: `WAIT=540 AFTER=<time> sh <this skill>/shared/tuner/pull-values.sh com.example.app`.
6. If it stops with "No new Save" (exit code 2), run it again with the `AFTER` it prints. After two waits with no Save, stop and ask the person to tell you when they tapped Save. Then run it with no `WAIT`: it takes the file as it is now, and tells how long ago Save was tapped. A time that does not fit means another iPhone: run it with `DEVICE=<identifier>` for one of the iPhones it names.
7. If it can't reach the iPhone, ask the person to unlock it or plug it in, and run it again. If it still fails, ask them to tap **Copy prompt** (next to Close) and paste the text here. It has their saved changes and the haptic on the screen, with every value exact.

Do not change the block in `TuneHaptics.swift` while the person tunes: a haptic whose start value changes loses its tuning. They do not need a new build after you write values back. The tuner plays its own newest values.

When the person says **done**, run the script one more time with no `WAIT`, and with the last `AFTER`. Write back what was saved since. If it lists names that are NOT saved, ask if they want those too. A yes means: ask them to tap Save on each. Then go to step 5.

## 4. Write the values back into the code

The file has:

- `saved.changed`: the names that are saved and are not the start values any more. Write back only these, and of these only the ones saved since your last pull. With an empty list, change nothing and say so. If you wrote a name back after an earlier Save and it is not in the list now, the person went back to the start: put the start value back.
- `saved.times`: when the person saved each name.
- `saved.values`: the values to write.
  - `haptics.<name>`: a list of `tap` and `hold` items, in seconds, with `intensity` and `sharpness` from 0 to 1.
  - `system.<name>`: `kind` (`success`, `warning`, `error`, `selection`, `impactLight`, `impactMedium`, `impactHeavy`, `impactSoft`, `impactRigid`) and `intensity`. Only an impact uses `intensity`.
  - `numbers.<name>`: the value.
- `saved.at`: when the person last tapped Save.
- `start`: the values the app had when it was built.
- `draft` and `unsaved`: work that is not saved. Do not write it.

These are the person's choices, made by feel. Use them exactly.

**Before you write a system haptic whose `kind` changed,** check it against "System feedback" in [`rules.md`](../rules.md): each one is for its meaning. A `success` on a trigger that is not the outcome of a task is a finding, and so is an impact on a value that moves one step. If the new kind breaks the rule, do not write it yet. Tell the person which rule and why it matters, name the kind that fits the meaning and is nearest in feel, and let them choose. Then write what they choose.

**Custom pattern in a file.** In `<name>.ahap`, replace the `HapticTransient` and `HapticContinuous` events with the list: `tap` → `HapticTransient`, `hold` → `HapticContinuous` with `EventDuration`. Keep `Metadata`.

**Custom pattern in Swift code.** Change the numbers where they are, and keep the code's shape:

- One `CHHapticEvent` for each item, in time order: `tap` → `.hapticTransient`, `hold` → `.hapticContinuous` with `duration:`. Add or remove events when the take has a different count.
- A number that came from a named constant: change the constant, not the call. If two events shared a constant and now need different values, split it, and say so.
- A dictionary for `CHHapticPattern(dictionary:)`: the same keys as an `.ahap` file.

For both, keep the sound events, the dynamic parameters and the parameter curves. If a curve belonged to a hold that moved or changed length, move its time with the hold and tell the person to check it.

**System haptic.** Change the app's own line (the one in the `#else`, or the one after the tuner's `return`) with the table in step 1, read from right to left. Write `intensity:` only for an impact, and leave it out at 1. If the kind changed between a notification, a selection and an impact in UIKit, change the generator class too.

**Number.** Change the constant.

Then check each pattern against [`pattern-limits.md`](../pattern-limits.md). If a value breaks a limit, do not change it. Tell the person which limit and why it matters, and let them choose.

## 5. Remove the tuner

Do this when the person says **done**, not after each Save.

1. Delete `TuneHaptics.swift` and `TuneHapticsButtons.swift` from the project.
2. Remove `.tuneHaptics()` and every block from step 1: the `#if`, `#else` and `#endif` lines with `// tune-haptics`, and the tuner's lines between them. Keep the app's own line from each `#else`, with no `#if` around it.
3. Delete the pulled `tune-haptics.json`.
4. Build. Search the project for `tune-haptics`, `TuneHaptics` and `tuneHaptics`: there must be no match.
5. Ask the person to run the app and do each moment once more. Now the app's own code plays, with its sounds and curves, so this is the feel that ships.

**Done when** each name in `saved.changed` has its tuned value in the code, the three searches find nothing, and the project builds.
