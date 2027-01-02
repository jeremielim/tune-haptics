#!/bin/sh
# Copies the shared haptic rules into each haptic skill's shared/ folder.
# Run from any folder: sh skills/ios-haptics-shared/sync.sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
for skill in review-ios-haptics add-ios-haptics design-haptic-pattern; do
  mkdir -p "$here/../$skill/shared"
  for file in rules.md pattern-limits.md materials.md video.md video-frames.sh measure-sound.py SOURCES.md; do
    cp "$here/$file" "$here/../$skill/shared/$file"
  done
  echo "synced: $skill"
done
# The tuner's code lives in the Swift package. The skills get a copy of the one file and
# of the script that reads the iPhone.
package="$here/../.."
cp "$package/Sources/TuneHaptics/TuneHaptics.swift" "$here/tuner/TuneHaptics.swift"
cp "$package/Tools/pull-values.sh" "$here/tuner/pull-values.sh"
echo "synced tuner: from the Swift package"
# The tuner goes only to the skills that write haptics. A review changes no file.
for skill in add-ios-haptics design-haptic-pattern; do
  mkdir -p "$here/../$skill/shared/tuner"
  for file in tuner.md TuneHaptics.swift pull-values.sh; do
    cp "$here/tuner/$file" "$here/../$skill/shared/tuner/$file"
  done
  echo "synced tuner: $skill"
done
