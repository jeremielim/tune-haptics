#!/bin/bash
# Copies the tuner's values off the iPhone, so nobody pastes or types anything.
# The coding AI runs this after it adds the tuner (shared/tuner/tuner.md). save-ahap.sh
# runs it too, to write the .ahap files with no AI.
#
#   WAIT=540 sh pull-values.sh <bundle id> [out file]    waits for the next tap on Save
#   sh pull-values.sh <bundle id> [out file]             takes the file as it is now
#
# WAIT=<seconds>: looks every 3 s until the person taps Save, then prints the file. If nobody
# taps Save in that time, it stops with exit code 2. Run it again to wait more.
# AFTER=<time>: with WAIT, takes a Save newer than this one. Give the "saved.at" of the last
# file, so a Save made while you worked is not missed. With no AFTER, it waits for a Save
# newer than the start of the script.
#
# Where it reads:
# 1. A real iPhone that Xcode knows (cable, or Wi-Fi after "Connect via network"): the one
#    that connected last. If Xcode knows more, the script names them. Set
#    DEVICE=<identifier or name> to read from one of them. With WAIT, it looks at each one.
# 2. If Xcode knows no iPhone, the booted Simulator (to test the loop; it plays no haptics).
#    If an iPhone is known but not in reach, or the list of iPhones can't be read, it does
#    not use a Simulator: that file is not the person's tuning. Set SIMULATOR=<udid> to
#    read from a Simulator on purpose.
#
# After the copy it prints the file, when Save was tapped, and what is not saved yet.
# QUIET=1: it does not print the file.
set -euo pipefail

BUNDLE="${1:?Give the app bundle ID, for example com.example.app}"
OUT="${2:-tune-haptics.json}"
SOURCE="Documents/tune-haptics.json"
WAIT="${WAIT:-0}"
EVERY="${EVERY:-3}"
AFTER="${AFTER:-}"
if [ "$WAIT" -gt 0 ] && [ -z "$AFTER" ]; then AFTER="$(date -u +%Y-%m-%dT%H:%M:%SZ)"; fi
LIST="$(mktemp)"
COPY="$(mktemp)"
trap 'rm -f "$LIST" "$COPY"' EXIT

# Prints the file, then what matters in it. The times in the file are UTC.
report() {
  if [ -z "${QUIET:-}" ]; then cat "$OUT"; echo; fi
  python3 -I - "$OUT" <<'FACTS'
import datetime, json, sys
try:
    data = json.load(open(sys.argv[1]))
except Exception:
    print("The file is not JSON. Ask the person to tap Save again."); sys.exit(0)
saved = data.get("saved")
if saved:
    then = datetime.datetime.fromisoformat(saved["at"].replace("Z", "+00:00"))
    ago = int((datetime.datetime.now(datetime.timezone.utc) - then).total_seconds())
    print(f"Save tapped {ago} s ago. For the next wait: AFTER={saved['at']}")
    print("Changed and saved: " + (", ".join(saved.get("changed", [])) or "nothing"))
else:
    print("Save is NOT tapped yet. Ask the person to tap Save in the tuner.")
if data.get("unsaved"):
    print("Changed and NOT saved, do not write these: " + ", ".join(data["unsaved"]))
FACTS
}

# With WAIT, only a file with a newer Save counts. Both times are UTC in one format, so they
# compare as text.
is_new() {
  [ "$WAIT" -eq 0 ] && return 0
  python3 -I - "$COPY" "$AFTER" <<'NEW' 2>/dev/null
import json, sys
saved = json.load(open(sys.argv[1])).get("saved") or {}
sys.exit(0 if saved.get("at", "") > sys.argv[2] else 1)
NEW
}

# Prints "identifier<TAB>name" for each physical iPhone Xcode has paired with, newest
# connection first. Fails when the list can't be read.
phones() {
  xcrun devicectl list devices --json-output "$LIST" >/dev/null 2>&1 || return 1
  python3 -I - "$LIST" <<'PY'
import json, sys
devices = json.load(open(sys.argv[1]))["result"]["devices"]
phones = [d for d in devices
          if d["hardwareProperties"].get("reality") == "physical"
          and d["hardwareProperties"].get("platform") == "iOS"
          and d.get("connectionProperties", {}).get("pairingState") == "paired"]
phones.sort(key=lambda d: d["connectionProperties"].get("lastConnectionDate", ""), reverse=True)
for d in phones:
    print(d["identifier"] + "\t" + d["deviceProperties"].get("name", "iPhone"))
PY
}

# Names the other iPhones Xcode knows. One of them can have the newer values.
others() {
  local rest
  rest="$(printf '%s\n' "$DEVICES" | awk -F'\t' -v id="$1" '$1 != "" && $1 != id { print "  " $2 ": DEVICE=" $1 }')"
  if [ -n "$rest" ]; then
    echo "Xcode knows more iPhones. If these values are old, read from the one the person tuned on:"
    echo "$rest"
  fi
}

# One look at each place. Returns 0 when it has the file in $OUT.
look() {
  DEVICES=""
  MISSED=0
  if [ -n "${DEVICE:-}" ]; then
    # the person's choice: only this iPhone
    DEVICES="$DEVICE"$'\t'"$DEVICE"
  elif [ -z "${SIMULATOR:-}" ]; then
    # No list is not the same as no iPhone: the person's tuning can be on one.
    if ! DEVICES="$(phones)"; then
      PROBLEM="Could not get the list of iPhones from Xcode (xcrun devicectl list devices).
Try again. To read from a Simulator on purpose, set SIMULATOR=<udid>."
      return 1
    fi
  fi

  PROBLEM=""
  while IFS=$'\t' read -r ID NAME; do
    [ -z "$ID" ] && continue
    if xcrun devicectl device copy from --timeout 10 --device "$ID" --domain-type appDataContainer \
        --domain-identifier "$BUNDLE" --source "$SOURCE" --destination "$COPY" >/dev/null 2>&1 </dev/null; then
      is_new || continue
      cp "$COPY" "$OUT"
      echo "Copied from $NAME: $OUT"
      report
      others "$ID"
      return 0
    fi
    PROBLEM="${PROBLEM}Could not reach $NAME. Is it unlocked and on the same Wi-Fi, or on the cable?
"
    MISSED=1
  done <<< "$DEVICES"

  if [ "$MISSED" = 1 ]; then
    PROBLEM="${PROBLEM}No copy. Unlock the iPhone or plug it in, then try again.
To read from a Simulator instead, set SIMULATOR=<udid> and not DEVICE."
    return 1
  fi
  [ -n "$DEVICES" ] && return 1

  if CONTAINER="$(xcrun simctl get_app_container "${SIMULATOR:-booted}" "$BUNDLE" data 2>/dev/null)" && [ -f "$CONTAINER/$SOURCE" ]; then
    cp "$CONTAINER/$SOURCE" "$COPY"
    is_new || return 1
    cp "$COPY" "$OUT"
    echo "Copied from the Simulator: $OUT"
    report
    return 0
  fi
  PROBLEM="No values found. Run the app, open the tuner and tap Save, then try again."
  return 1
}

if [ "$WAIT" -eq 0 ]; then
  if look; then exit 0; fi
  echo "$PROBLEM" >&2
  exit 1
fi

END=$((SECONDS + WAIT))
while :; do
  if look; then exit 0; fi
  [ "$SECONDS" -ge "$END" ] && break
  sleep "$EVERY"
done
echo "No new Save in $WAIT s. To go on, run it again with AFTER=$AFTER" >&2
[ -n "$PROBLEM" ] && echo "$PROBLEM" >&2
exit 2
