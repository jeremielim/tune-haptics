#!/bin/bash
# Turns a video into sheets of frames, with the time of each frame, so an AI that cannot
# play a video can look at it. The steps are in video.md.
#
#   bash video-frames.sh <video> <out folder>                  the full video, 60 frames at most
#   bash video-frames.sh <video> <out folder> <start> <end>    each frame from start to end, in seconds
#
# STEP=<seconds>: the time between two frames in the first form. The default is 0.1, or more
# for a video longer than 6 s.
# CROP=<width:height:x:y>: looks at one part of the picture, in the video's own pixels.
#
# It prints the time of each frame, sheet by sheet and row by row, in the order of the
# pictures. It also writes sound.wav when the video has sound. It needs ffmpeg.
set -euo pipefail

VIDEO="${1:?Give the video file}"
OUT="${2:?Give a folder for the sheets}"
START="${3:-}"
END="${4:-}"

for tool in ffmpeg ffprobe; do
  command -v "$tool" >/dev/null || { echo "No $tool on this Mac. Install it: brew install ffmpeg" >&2; exit 1; }
done
[ -f "$VIDEO" ] || { echo "No file: $VIDEO" >&2; exit 1; }
if [ -n "$START" ] && [ -z "$END" ]; then echo "Give an end time too." >&2; exit 1; fi

probe() { ffprobe -v error "$@" "$VIDEO" | head -1; }
duration=$(probe -show_entries format=duration -of csv=p=0)
# A file can have more than one video track. Take the default one, as a player does, else the
# first, and use the same one for the facts and for the frames. V leaves out cover pictures.
track=$(ffprobe -v error -select_streams V -show_entries stream=index:stream_disposition=default \
  -of csv=p=0 "$VIDEO" | awk -F, 'NR == 1 { t = $1 } $2 == 1 { t = $1; exit } END { print t }')
[ -n "$track" ] || { echo "No picture in $VIDEO" >&2; exit 1; }
rate=$(probe -select_streams "$track" -show_entries stream=avg_frame_rate -of csv=p=0)
size=$(probe -select_streams "$track" -show_entries stream=width,height -of csv=p=0:s=x)
fps=$(awk -v r="${rate%,}" 'BEGIN { split(r, p, "/"); printf "%.0f", p[2] ? p[1] / p[2] : p[1] }')
echo "Video: $duration s, $size, about $fps frames each second"

if [ -n "$START" ]; then
  name="close-$START-$END"
  columns=4; rows=2; box=480:720
  pick="between(t,$START,$END)"
  stop=(-t "$(awk -v e="$END" 'BEGIN { print e + 0.1 }')")
else
  name="all"
  columns=5; rows=3; box=320:480
  step="${STEP:-$(awk -v d="$duration" 'BEGIN { s = d / 60; if (s < 0.1) s = 0.1; printf "%.3f", s }')}"
  # 1 ms less than the step: frame times are rounded.
  pick="isnan(prev_selected_t)+gte(t-prev_selected_t,$step-0.001)"
  stop=()
  echo "One frame each $step s"
fi

mkdir -p "$OUT"
rm -f "$OUT/$name"-[0-9]*.png
# The full form writes the sound again. Do not leave the sound of an earlier video.
[ -n "$START" ] || rm -f "$OUT/sound.wav"
filters="select='$pick',showinfo${CROP:+,crop=$CROP},scale=$box:force_original_aspect_ratio=decrease"
# Wide pink lines: with thin gray ones, the floor of one row looks like a shelf in the next.
filters="$filters,tile=${columns}x$rows:padding=24:margin=24:color=magenta"
log=$(mktemp)
trap 'rm -f "$log"' EXIT
ffmpeg -nostdin -hide_banner -nostats -y ${stop[@]+"${stop[@]}"} -i "$VIDEO" -map "0:$track" -vf "$filters" \
  -fps_mode passthrough "$OUT/$name-%02d.png" 2>"$log" || { tail -5 "$log" >&2; exit 1; }

times=$(sed -nE 's/.*showinfo.* pts_time:([0-9.]+).*/\1/p' "$log")
[ -n "$times" ] || { echo "No frames in that range." >&2; exit 1; }
echo "Each sheet has $columns frames in a row. Pink lines divide the frames: each frame is the full picture at one time."
echo "$times" | awk -v c="$columns" -v r="$rows" -v path="$OUT/$name" '
  { i = NR - 1
    if (i % (c * r) == 0) printf "%s\n%s-%02d.png", (i ? "\n" : ""), path, i / (c * r) + 1
    if (i % c == 0) printf "\n  row %d:", (i % (c * r)) / c + 1
    printf " %.3f", $1 }
  END { print "" }'

if [ -z "$START" ]; then
  if [ -n "$(probe -select_streams a:0 -show_entries stream=index -of csv=p=0)" ]; then
    ffmpeg -nostdin -v error -y -i "$VIDEO" -vn -ac 1 -af aresample=async=1:first_pts=0 "$OUT/sound.wav"
    echo; echo "Sound: $OUT/sound.wav, with the same start as the picture"
  else
    echo; echo "Sound: none"
  fi
fi
