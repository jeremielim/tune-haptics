#!/bin/bash
# Checks video-frames.sh on fixtures/drop/drop.mp4: 2 s, 60 frames each second, with sound.
# Run: bash skills/ios-haptics-evals/check_video_frames.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
script="$here/../ios-haptics-shared/video-frames.sh"
video="$here/fixtures/drop/drop.mp4"
command -v ffmpeg >/dev/null || { echo "Video frames: NOT CHECKED, no ffmpeg (brew install ffmpeg)"; exit 0; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail() { echo "VIDEO FRAMES FAILED: $1"; exit 1; }

out=$(bash "$script" "$video" "$work/a b")
grep -q "row 2: 0.500 0.600 0.700 0.800 0.900" <<<"$out" || fail "the full video has wrong times: $out"
[ -s "$work/a b/all-02.png" ] && [ ! -e "$work/a b/all-03.png" ] || fail "20 frames must make 2 sheets"
[ -s "$work/a b/sound.wav" ] || fail "no sound.wav"

out=$(bash "$script" "$video" "$work/a b" 0.55 0.65)
grep -q "row 1: 0.550 0.567 0.583 0.600" <<<"$out" || fail "a range must have each frame: $out"
[ -s "$work/a b/close-0.55-0.65-01.png" ] || fail "no close sheet"

ffmpeg -nostdin -v error -i "$video" -an -c copy "$work/silent.mp4"
bash "$script" "$work/silent.mp4" "$work/silent" | grep "Sound: none" >/dev/null || fail "a silent video must work"

# The same folder again, now with a video that has no sound.
[ -s "$work/a b/sound.wav" ] || fail "a close look must keep sound.wav"
bash "$script" "$work/silent.mp4" "$work/a b" >/dev/null
[ ! -e "$work/a b/sound.wav" ] || fail "a silent video must not leave the old sound.wav"

# Two video tracks: the facts and the frames must come from the default one.
ffmpeg -nostdin -v error -f lavfi -i color=red:s=320x240:r=30:d=1 -f lavfi -i color=blue:s=160x120:r=10:d=1 \
  -map 0:v -map 1:v -c:v libx264 -pix_fmt yuv420p -disposition:v:0 0 -disposition:v:1 default "$work/two.mp4"
out=$(bash "$script" "$work/two.mp4" "$work/two" 0 0.35)
grep -q "160x120, about 10 frames" <<<"$out" || fail "wrong facts for two tracks: $out"
grep -q "row 1: 0.000 0.100 0.200 0.300$" <<<"$out" || fail "wrong frames for two tracks: $out"

if bash "$script" "$video" "$work/x" 5 6 >/dev/null 2>&1; then fail "a range after the end must stop"; fi
echo "Video frames: right times, sheets and sound"
