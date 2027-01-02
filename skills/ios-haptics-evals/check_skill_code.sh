#!/bin/sh
# Checks the haptic skills' own code: the Swift in add-ios-haptics/ios-apis.md
# must compile for iOS 17, the tuner must compile in every kind of app and leave only
# its calls in a Release build, pull-values.sh must read the right device, save-ahap.sh
# must write the right .ahap file, video-frames.sh must give the right frame times,
# measure-sound.py must find the right hits, the .ahap examples must load as Core Haptics patterns,
# each skill's shared/ folder must be the same as ios-haptics-shared/, and the tuner there
# must be the same as the one in the Swift package (Sources/TuneHaptics).
# Run from any folder: sh skills/ios-haptics-evals/check_skill_code.sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
skills="$here/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

for skill in review-ios-haptics add-ios-haptics design-haptic-pattern; do
  for file in rules.md pattern-limits.md materials.md video.md video-frames.sh measure-sound.py SOURCES.md; do
    if ! cmp -s "$skills/ios-haptics-shared/$file" "$skills/$skill/shared/$file"; then
      echo "SHARED FAILED: $skill/shared/$file differs. Run: sh skills/ios-haptics-shared/sync.sh"
      exit 1
    fi
  done
done
for skill in add-ios-haptics design-haptic-pattern; do
  for file in tuner.md TuneHaptics.swift pull-values.sh; do
    if ! cmp -s "$skills/ios-haptics-shared/tuner/$file" "$skills/$skill/shared/tuner/$file"; then
      echo "SHARED FAILED: $skill/shared/tuner/$file differs. Run: sh skills/ios-haptics-shared/sync.sh"
      exit 1
    fi
  done
done
package="$skills/.."
if ! cmp -s "$package/Sources/TuneHaptics/TuneHaptics.swift" "$skills/ios-haptics-shared/tuner/TuneHaptics.swift" ||
   ! cmp -s "$package/Tools/pull-values.sh" "$skills/ios-haptics-shared/tuner/pull-values.sh"; then
  echo "SHARED FAILED: the tuner in ios-haptics-shared/tuner differs from the Swift package. Run: sh skills/ios-haptics-shared/sync.sh"
  exit 1
fi
echo "Shared: the three skills have the same rules, and two have the same tuner as the Swift package"

python3 -I - "$skills" "$work" <<'PY2'
import re, sys, json, pathlib
skills, work = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
docs = [p for name in ("review-ios-haptics", "add-ios-haptics", "design-haptic-pattern")
        for p in sorted((skills / name).glob("*.md"))]
docs.append(skills / "ios-haptics-shared" / "materials.md")
swift = [b for p in docs for b in re.findall(r"```swift\n(.*?)```", p.read_text(), re.S)]
(work / "Snippets.swift").write_text("\n".join(swift))
n = 0
for p in docs:
    for block in re.findall(r"```json\n(.*?)```", p.read_text(), re.S):
        data = json.loads(block)
        if "Pattern" not in data:          # a single event: wrap it
            data = {"Version": 1.0, "Pattern": [data]}
        n += 1
        (work / f"example{n}.ahap").write_text(json.dumps(data))
# The sound example names sent.wav. Core Haptics rejects an event whose sound file is missing.
import wave
with wave.open(str(work / "sent.wav"), "w") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(44100)
    w.writeframes(b"\x00\x00" * 4410)
print(f"{len(swift)} Swift blocks, {n} AHAP examples")
PY2

sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
xcrun swiftc -typecheck -swift-version 6 -sdk "$sdk" \
  -target arm64-apple-ios17.0-simulator "$work/Snippets.swift"
echo "Swift: compiles for iOS 17 (Swift 6 mode)"

# The tuner in an app: its calls from an actor, from a nonisolated function and in a view.
# An app can have the main actor as its default isolation, and the calls must still build.
tuner="$skills/ios-haptics-shared/tuner/TuneHaptics.swift"
cat > "$work/HostApp.swift" <<'SWIFT'
import SwiftUI
actor Uploader {
    func finished() -> Double {
        if TuneHaptics.play("like") { return 0 }
        if TuneHaptics.playSystem("dotLands") { return 0 }
        return TuneHaptics.number("landGap", 0.1)
    }
}
nonisolated func fromAnywhere() -> Double {
    TuneHaptics.play("like")
    return TuneHaptics.number("landGap", 0.1)
}
struct Root: View {
    @State private var isOn = false
    var body: some View {
        Text("Posts").tuneHapticsFeedback("bookmark", .selection, trigger: isOn)
            .tuneHaptics { name in
                if name == "like" { Button("Like") { TuneHaptics.play("like") } }
            }
            .sheet(isPresented: $isOn) { Text("New post").tuneHaptics() }
    }
}
// An app that uses the Swift package says what to tune, with no `#if DEBUG` of its own.
struct PackageRoot: View {
    var body: some View {
        Text("Posts")
            .tuneHaptics(
                ahap: ["like"], patterns: ["sent": [.tap(at: 0, intensity: 1, sharpness: 0.5)]],
                system: ["bookmark": .selection, "dotLands": .impact(.light, intensity: 0.5)],
                numbers: [TunerNumber("landGap", 0.1, in: 0.02...0.4, title: "Time between ticks", unit: "s", under: "dotLands")]
            ) { name in Text(name) }
    }
}
SWIFT
for isolation in nonisolated MainActor; do
  for build in "-D DEBUG" ""; do
    # $build is two words or none, on purpose
    xcrun swiftc -typecheck -swift-version 6 -default-isolation "$isolation" -sdk "$sdk" \
      -target arm64-apple-ios17.0-simulator $build "$tuner" "$work/HostApp.swift"
  done
done
echo "Tuner: compiles for iOS 17 (Swift 6 mode, Debug and Release, both default isolations)"

# A Release build has the calls, the three small types that say what to tune, and no more
# of the tuner.
xcrun swiftc -O -parse-as-library -emit-object -swift-version 6 -sdk "$sdk" \
  -target arm64-apple-ios17.0-simulator -module-name App -o "$work/release.o" "$tuner"
if nm "$work/release.o" | xcrun swift-demangle | grep -E "App\.Tuner|tune-haptics" |
    grep -vE "App\.Tuner(Event|SystemHaptic|Number)\b"; then
  echo "TUNER FAILED: a Release build still has the tuner's own code (above)"
  exit 1
fi
echo "Tuner: a Release build has only the calls"

bash "$here/check_pull_values.sh"
bash "$here/check_save_ahap.sh"
bash "$here/check_video_frames.sh"
python3 "$here/check_measure_sound.py"

cat > "$work/load.swift" <<'SWIFT'
import CoreHaptics
import Foundation
var failed = false
for path in CommandLine.arguments.dropFirst() {
    let data = try Data(contentsOf: URL(fileURLWithPath: path))
    let object = try JSONSerialization.jsonObject(with: data)
    guard let raw = object as? [String: Any] else { fatalError("not a dictionary") }
    // CHHapticPattern wants CHHapticPattern.Key keys.
    func keyed(_ value: Any) -> Any {
        if let d = value as? [String: Any] {
            return Dictionary(uniqueKeysWithValues: d.map { (CHHapticPattern.Key(rawValue: $0.key), keyed($0.value)) })
        }
        if let a = value as? [Any] { return a.map(keyed) }
        return value
    }
    do {
        _ = try CHHapticPattern(dictionary: keyed(raw) as! [CHHapticPattern.Key: Any])
        print("AHAP ok: \(URL(fileURLWithPath: path).lastPathComponent)")
    } catch {
        print("AHAP FAILED: \(path): \(error)")
        failed = true
    }
}
exit(failed ? 1 : 0)
SWIFT
xcrun swiftc -o "$work/load" "$work/load.swift" 2>/dev/null
cd "$work"
./load example*.ahap
