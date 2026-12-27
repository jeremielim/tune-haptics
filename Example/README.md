# Posts, the example app

A small feed that plays a developer's own app. It uses the TuneHaptics package from the top of this repo, and it has five things to tune:

| In the app | Name | Kind | In the tuner |
| --- | --- | --- | --- |
| Like | `like` | Custom pattern, `like.ahap` | Pad, Timeline |
| Send, at the end | `sent` | Custom pattern, `sent.ahap` | Pad, Timeline |
| Bookmark | `bookmark` | System haptic, SwiftUI `.sensoryFeedback` | The nine system haptics |
| Send, each dot that lands | `dotLands` | System haptic, UIKit impact | The nine system haptics, Strength |
| Send, the time between two dots | `landGap` | Number | A slider under `dotLands` |

Where to look: `PostsApp/PostsApp.swift` says what to tune. `PostsApp/Haptic.swift` lets the tuner go first. `PostsApp/HapticPlayer.swift` is the app's own player, for a Release build. `PostsApp/TuneHapticsButtons.swift` gives the tuner the app's own buttons.

## Run

1. Make `Signing.local.xcconfig` in this folder, with your own team and a bundle ID of your own:

   ```
   DEVELOPMENT_TEAM = ABCDE12345
   POSTS_BUNDLE_ID = com.yourname.posts
   ```

2. Open `Posts.xcodeproj`, pick your iPhone, and press Run. The Simulator shows the tuner but plays no haptics.

`project.yml` makes the Xcode project. After a change to it, run `xcodegen generate` in this folder.

## Try the loop

1. Tap a heart. You feel `like`. The pill at the bottom follows the haptic the app played last.
2. Tap the pill. It grows into the tuner's sheet. The heart is at the top, bigger. Tap it to feel the haptic.
3. **Pad**: touch to feel. Up is stronger, right is crisper, and a finger that stays down is a hold. The red button counts 3 · 2 · 1, then you tap the rhythm. It stops by itself 1.5 s after your last touch. The arrow next to it brings the old pattern back.
4. **Timeline**: drag a mark, up and down for strength or sharpness, left and right for time. Drag the white bar on a hold to change its length. Double-tap Strength to add a tap. **Delete** removes the picked mark, and the arrow next to Play brings it back.
5. On the Mac, in this folder, start the script with your bundle ID:

   ```sh
   WATCH=1 sh ../Tools/save-ahap.sh com.yourname.posts
   ```

6. Tap **Save** on `like`. On the Mac, the script says `Wrote PostsApp/like.ahap`. Look at the change with `git diff PostsApp/like.ahap`.
7. Tap the name at the top, then `dotLands`. Drag **Time between ticks**, then tap **Save**. The script names `dotLands` and `landGap` with their values. They are in Swift code, so the script does not write them.
8. Control-C stops the script. Run the app again: the tuner starts from the new `like.ahap`.

## UI tests

Ten tests with real touches, on a Simulator: a take on the pad, a system haptic plus a number, the live button in the sheet, Close in the count-in, a sheet that closes in the count-in, a change that stays with no Save, Copy prompt, the Timeline's marks, and Undo after Delete.

```sh
xcodebuild test -project Posts.xcodeproj -scheme Posts -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Launch arguments, for tests: `-tuner-open` opens the tuner, `-tuner-show <name>` shows one haptic, `-tuner-mode <pad|timeline>` picks the tab, `-tuner-save` taps Save at launch, `-tuner-fresh` starts from the values in the code and not from the saved file.
