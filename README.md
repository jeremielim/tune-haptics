# tune-haptics

Feel and polish haptics inside your own iOS app, on your iPhone.

This repo has two things:

- **TuneHaptics**, a Swift package. It puts a tuner over your app in Debug builds. You change a haptic by feel, tap **Save**, and one script writes your `.ahap` files. No AI, and nothing to paste.
- **Three haptic skills** for AI coding tools such as Claude Code. They review, add and design haptics in an iOS app, and they can use the same tuner.

## The tuner

A pill sits at the bottom of your app. Tap it, and a sheet opens with your own button at the top and the controls for its haptic:

| Kind of haptic | In your code | In the tuner |
| --- | --- | --- |
| Custom pattern | An `.ahap` file, or Core Haptics events in Swift | A **Pad** to record a take, and a **Timeline** to drag each tap and hold |
| System haptic | `.sensoryFeedback(…)`, or a `UIFeedbackGenerator` call | A row with the nine system haptics, and a Strength slider for an impact |
| Number | A constant, such as a gap between two ticks | A slider |

The tuner shows only in Debug builds. In a Release build, the tuner is off and your own haptics play.

### It needs

- Xcode 16.3 or later.
- iOS 17 or later, and a SwiftUI app.
- A real iPhone that runs the app from Xcode. The Simulator shows the tuner but plays no haptics.

### Add it

1. In Xcode, choose **File › Add Package Dependencies**.
2. Paste `https://github.com/jeremielim/tune-haptics`.
3. Set **Dependency Rule** to **Up to Next Major Version** from `0.1.0`.
4. Add the **TuneHaptics** library to your app target.

### Use it

1. Say what to tune, on the root view:

   ```swift
   import SwiftUI
   import TuneHaptics

   @main
   struct PostsApp: App {
       var body: some Scene {
           WindowGroup {
               FeedView()
                   .tuneHaptics(
                       ahap: ["like", "sent"],   // like.ahap and sent.ahap in the app
                       system: ["bookmark": .selection, "dotLands": .impact(.light, intensity: 0.5)],
                       numbers: [
                           TunerNumber("landGap", 0.1, in: 0.02...0.4, title: "Time between ticks", unit: "s", under: "dotLands")
                       ]
                   ) { name in
                       TunedButtons(name: name)
                   }
           }
       }
   }

   /// Your own button for each haptic, with sample data. `@State` lets a tap change it, and
   /// a haptic with a trigger needs that change to play.
   struct TunedButtons: View {
       let name: String
       @State private var isSaved = false

       var body: some View {
           switch name {
           case "bookmark": BookmarkButton(isSaved: $isSaved)
           default: EmptyView()   // no button: the tuner shows the haptic's graph
           }
       }
   }
   ```

   For a pattern in Swift code, add `patterns:` after `ahap:`, with the same taps and holds as your code:

   ```swift
   patterns: [
       "knock": [
           .tap(at: 0, intensity: 0.8, sharpness: 0.4),
           .hold(at: 0.12, duration: 0.2, intensity: 0.5, sharpness: 0.2)
       ]
   ],
   ```

   Give only the lists your app has. A sheet hides the tuner, so add `.tuneHaptics()` to the sheet's content too.

2. Let the tuner go first where the app plays each haptic:

   ```swift
   // a custom pattern
   if TuneHaptics.play("like") { return }
   myPlayer.play("like")                       // your own code, for a Release build

   // a system haptic, UIKit
   if TuneHaptics.playSystem("dotLands") { return }
   UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.5)

   // a system haptic, SwiftUI
   .tuneHapticsFeedback("bookmark", .selection, trigger: isSaved)

   // a number
   let gap = TuneHaptics.number("landGap", 0.1)
   ```

3. Run the app on your iPhone and do the moment. Tap the pill at the bottom. Change the haptic by feel, then tap **Save**.

The tuner plays taps and holds. A sound, a parameter curve or a dynamic parameter in an `.ahap` file stays in the file, and does not play while the tuner plays the pattern.

### Bring the values into your code

Save keeps the haptic on the screen, and its numbers, on the iPhone. Save each haptic you change. A script on the Mac brings the saved values into your project. Get the scripts once:

```sh
git clone https://github.com/jeremielim/tune-haptics ~/tune-haptics
```

Then, in your project folder, with your app's bundle ID:

```sh
WATCH=1 sh ~/tune-haptics/Tools/save-ahap.sh com.example.app
```

Each Save on the iPhone now writes the taps and holds into the `.ahap` file with the same name. Sounds, parameter curves and Metadata stay as they are. Control-C stops it. With no `WATCH`, it takes the last Save and stops.

- The iPhone must be one that Xcode knows, on the cable or on the same Wi-Fi.
- "Saved" in the tuner means saved on the iPhone. Your code has the values when the script says `Wrote …`.
- The script does not write over a file that changed after you saved that haptic. `FORCE=1` writes anyway.
- With more than one iPhone, it takes the newest Save and names the others. `DEVICE=<identifier>` reads from only one.
- Build the app again after it writes. The tuner then starts from the new file. Changes you did not save stay too.

A system haptic, a number and a pattern in Swift code are not in a file. The script names them with their values. Change them by hand, or give them to your AI coding tool: in the tuner, tap **Copy prompt** (next to Close) and paste it. It has your saved changes, the haptic on the screen, and what to do with them. The skills below do all of this for you.

### Try the example

[`Example`](Example) is a small app with five haptics to tune. Its README has the steps.

## The haptic skills

Three skills for AI coding tools. Each one does one haptic job in an iOS app. Most rules come from the haptic guides of Apple, Google and Meta. The rest are our own, and [`SOURCES.md`](skills/ios-haptics-shared/SOURCES.md) says which.

| Skill | Its job |
| --- | --- |
| [`review-ios-haptics`](skills/review-ios-haptics) | Reviews the haptics in an app or a screen. Changes no file. Returns a ranked list of what to fix first. From a video or a screen recording, it says which moments fit a haptic. |
| [`add-ios-haptics`](skills/add-ios-haptics) | Adds or changes the haptic for one moment. Decides if it needs one, picks a system haptic or a custom one, and wires it in Swift. It can also make a feel that follows the finger. |
| [`design-haptic-pattern`](skills/design-haptic-pattern) | Writes or tunes one custom `.ahap` pattern. Takes the values from the look, the motion, the sound or a video, and matches your app's style: realistic, stylized or minimal. |

To install them, run this in your project folder:

```sh
npx skills add jeremielim/tune-haptics
```

It asks which skills you want and which AI coding tools get them. It needs Node.js.

If you do not have Node.js, clone this repo and copy the three folders. For Claude Code, run this in the cloned folder:

```sh
mkdir -p ~/.claude/skills
cp -R skills/review-ios-haptics skills/add-ios-haptics skills/design-haptic-pattern ~/.claude/skills/
```

Then ask your AI coding tool, for example:

- "Review the haptics in this app."
- "Add a haptic for when the upload finishes."
- "Make a custom haptic for when the card lands. Make it cartoony."
- "Make a haptic that goes with `chime.wav`."
- "Look at `demo.mov` and tell me which haptics fit."

For a video, the AI looks at the frames as pictures and measures the sound. This needs `ffmpeg` (`brew install ffmpeg`). A screen recording at 60 frames each second works best.

The values are a first version. Tune them on a real iPhone.

`add-ios-haptics` and `design-haptic-pattern` offer the tuner when you ask to feel or polish a haptic. They do not need the Swift package: your AI coding tool copies the tuner's one file into your app, writes your values into your code after each Save, and removes the file when you finish.

The three skills share their rules. The rules live in [`skills/ios-haptics-shared`](skills/ios-haptics-shared), and each skill has a copy, so each one works alone. To change a rule or the tuner, read that folder's README. The tests for the skills are in [`skills/ios-haptics-evals`](skills/ios-haptics-evals).

## What is here

| Path | What it holds |
| --- | --- |
| `Sources/TuneHaptics/TuneHaptics.swift` | The tuner, in one file. The skills copy this same file into an app that does not use the package. |
| `Tools/save-ahap.sh` | Writes each Save into your `.ahap` files. |
| `Tools/pull-values.sh` | Copies the tuner's file off the iPhone. `save-ahap.sh` and your AI coding tool use it. |
| `Tests/` | Tests for how the tuner reads an `.ahap` file. Run them on a Simulator from Xcode. |
| `Example/` | A small app that uses the package, with UI tests for the tuner. |
| `skills/` | The three haptic skills, their shared rules and their tests. |

## Thanks

The idea of a tuning panel that lives inside your own app comes from [DialKit](https://github.com/joshpuckett/dialkit) by Josh Puckett, and its iOS port by [mikelikesdesign](https://github.com/mikelikesdesign/dialkit-ios). TuneHaptics shares no code with them.

## License

MIT. See [LICENSE](LICENSE).
