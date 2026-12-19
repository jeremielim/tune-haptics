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
# newer than the start of the script. With AFTER, it also says which names were saved since.
#
# Where it reads:
# 1. The real iPhones that Xcode knows (cable, or Wi-Fi after "Connect via network"). It
#    looks at each one and takes the file with the newest Save. It names the others, and
#    says when one could not be read. Set DEVICE=<identifier or name> to read from only one.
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
COPIES="$(mktemp -d)"
trap 'rm -rf "$LIST" "$COPIES"' EXIT

# Prints the file, then what matters in it. The times in the file are UTC.
report() {
  if [ -z "${QUIET:-}" ]; then cat "$OUT"; echo; fi
  python3 -I - "$OUT" "$AFTER" <<'FACTS'
import datetime, json, sys
def when(text):
    return datetime.datetime.fromisoformat(text.replace("Z", "+00:00"))
try:
    data = json.load(open(sys.argv[1]))
except Exception:
    print("The file is not JSON. Ask the person to tap Save again."); sys.exit(0)
saved = data.get("saved")
if saved:
    ago = int((datetime.datetime.now(datetime.timezone.utc) - when(saved["at"])).total_seconds())
    print(f"Save tapped {ago} s ago. For the next wait: AFTER={saved['at']}")
    changed = saved.get("changed", [])
    print("Changed and saved: " + (", ".join(changed) or "nothing"))
    if sys.argv[2]:
        since = sorted(name for name, at in saved.get("times", {}).items() if when(at) > when(sys.argv[2]))
        print("Saved since AFTER, write only these: "
              + (", ".join(name if name in changed else name + " (the start value)" for name in since) or "nothing"))
else:
    print("Save is NOT tapped yet. Ask the person to tap Save in the tuner.")
if data.get("unsaved"):
    print("Changed and NOT saved, do not write these: " + ", ".join(data["unsaved"]))
FACTS
}

# Picks the copy with the newest Save, from $COPIES/<number>.json. With WAIT, only a Save newer
# than AFTER counts. Prints the number, and nothing when no copy counts. What to say about the
# other iPhones goes to $COPIES/others.
newest() {
  python3 -I - "$COPIES" "$WAIT" "$AFTER" <<'NEWEST'
import datetime, json, pathlib, sys
folder, waits, after = pathlib.Path(sys.argv[1]), sys.argv[2] != "0", sys.argv[3]
def when(text):
    return datetime.datetime.fromisoformat(text.replace("Z", "+00:00"))
never = datetime.datetime.min.replace(tzinfo=datetime.timezone.utc)
now = datetime.datetime.now(datetime.timezone.utc)
found = []
for line in (folder / "phones").read_text().splitlines():
    number, device, name = line.split("\t")
    saved = wrote = None
    if (folder / f"{number}.ok").exists():
        try:
            data = json.loads((folder / f"{number}.json").read_text())
            wrote = when(data["wroteAt"]) if data.get("wroteAt") else never
            saved = when(data["saved"]["at"]) if data.get("saved") else never
        except Exception:
            # not a file of the tuner: the report says so, when there is no better one
            saved = wrote = never
    found.append((number, device, name, saved, wrote))
good = [one for one in found if one[3] is not None and (not waits or one[3] > when(after))]
if not good:
    sys.exit(0)
# the first one wins a tie: it connected last
best = max(good, key=lambda one: (one[3], one[4]))
lines = []
for one in found:
    number, device, name, saved, wrote = one
    if one is best:
        continue
    if saved is None:
        lines.append(f"  {name}: could not read it. It is not in reach, or the tuner is not on it. DEVICE={device}")
    elif saved == never:
        lines.append(f"  {name}: no Save on it. DEVICE={device}")
    else:
        lines.append(f"  {name}: an older Save, {int((now - saved).total_seconds())} s ago. DEVICE={device}")
if lines:
    lines.insert(0, "Xcode knows more iPhones. If the person tuned on one of these, read from it:")
(folder / "others").write_text("".join(line + "\n" for line in lines))
print(best[0])
NEWEST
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
  rm -f "$COPIES"/*
  touch "$COPIES/phones"
  NUMBER=0
  while IFS=$'\t' read -r ID NAME; do
    [ -z "$ID" ] && continue
    NUMBER=$((NUMBER + 1))
    printf '%s\t%s\t%s\n' "$NUMBER" "$ID" "$NAME" >> "$COPIES/phones"
    # all at once: one that is not in reach takes 10 s
    (
      if xcrun devicectl device copy from --timeout 10 --device "$ID" --domain-type appDataContainer \
          --domain-identifier "$BUNDLE" --source "$SOURCE" --destination "$COPIES/$NUMBER.json" >/dev/null 2>&1 </dev/null; then
        touch "$COPIES/$NUMBER.ok"
      fi
    ) &
  done <<< "$DEVICES"
  wait

  PICK="$(newest)"
  if [ -n "$PICK" ]; then
    cp "$COPIES/$PICK.json" "$OUT"
    echo "Copied from $(awk -F'\t' -v n="$PICK" '$1 == n { print $3 }' "$COPIES/phones"): $OUT"
    report
    cat "$COPIES/others"
    return 0
  fi
  while IFS=$'\t' read -r NUMBER ID NAME; do
    [ -f "$COPIES/$NUMBER.ok" ] && continue
    PROBLEM="${PROBLEM}Could not read the tuner's file on $NAME. Two things to check:
  Is the iPhone unlocked, and on the cable or on the same Wi-Fi?
  Did the app with the tuner run on it, and did you change or save a haptic?
"
    MISSED=1
  done < "$COPIES/phones"

  if [ "$MISSED" = 1 ]; then
    PROBLEM="${PROBLEM}No copy. Check these, then try again.
To read from a Simulator instead, set SIMULATOR=<udid> and not DEVICE."
    return 1
  fi
  [ -n "$DEVICES" ] && return 1

  if CONTAINER="$(xcrun simctl get_app_container "${SIMULATOR:-booted}" "$BUNDLE" data 2>/dev/null)" && [ -f "$CONTAINER/$SOURCE" ]; then
    cp "$CONTAINER/$SOURCE" "$COPIES/1.json"
    touch "$COPIES/1.ok"
    printf '1\tSimulator\tSimulator\n' > "$COPIES/phones"
    [ -n "$(newest)" ] || return 1
    cp "$COPIES/1.json" "$OUT"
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
