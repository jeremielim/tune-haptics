#!/bin/bash
# Writes the patterns you saved in the tuner into your project's .ahap files. No AI and
# nothing to paste.
#
#   sh save-ahap.sh <bundle id> [project folder]            takes the last Save
#   WAIT=540 sh save-ahap.sh <bundle id> [project folder]   waits for the next Save
#   WATCH=1 sh save-ahap.sh <bundle id> [project folder]    writes each Save, until Control-C
#
# With no project folder, it uses the current folder.
#
# What it does:
# 1. pull-values.sh (in this folder) copies the tuner's file off the iPhone. DEVICE,
#    SIMULATOR and AFTER work as they do there.
# 2. For each saved pattern that the tuner got from <name>.ahap, it finds <name>.ahap in
#    the project folder and replaces the taps and holds. Sounds, parameter curves, dynamic
#    parameters and Metadata stay as they are.
# 3. It names what it can't write, with the values: a system haptic, a number and a
#    pattern in Swift code are not in a file. Change those by hand, or give them to your
#    coding AI.
#
# Each pattern has its own Save time. The script does not write over a file that changed after
# you saved that pattern, also when you save another one later. FORCE=1 writes anyway.
# With AFTER or WATCH, it writes only what you saved since.
# Build the app again after it writes: the tuner then starts from the new file.
set -euo pipefail

BUNDLE="${1:?Give the app bundle ID, for example com.example.app}"
ROOT="${2:-.}"
HERE="$(cd "$(dirname "$0")" && pwd)"
PULL="$HERE/pull-values.sh"
[ -d "$ROOT" ] || { echo "No folder: $ROOT" >&2; exit 1; }
[ -f "$PULL" ] || { echo "pull-values.sh must be next to this script: $PULL" >&2; exit 1; }
VALUES="$(mktemp)"
NOTES="$(mktemp)"
# What this run wrote into each file. A file that still has it was not changed by the person.
WROTE="$(mktemp)"
trap 'rm -f "$VALUES" "$NOTES" "$WROTE"' EXIT
# Names saved at this time or before are done.
SINCE="${AFTER:-}"

# Writes the files from the copy in $VALUES.
write() {
  FORCE="${FORCE:-}" python3 -I - "$VALUES" "$ROOT" "$WROTE" "$SINCE" <<'WRITE'
import hashlib, json, os, re, sys
from datetime import datetime, timezone

values_path, root, wrote_path, since = sys.argv[1:5]
force = bool(os.environ.get("FORCE"))

def when(text):
    return datetime.fromisoformat(text.replace("Z", "+00:00"))

def mark(text):
    return hashlib.sha256(text.encode()).hexdigest()

try:
    wrote = json.load(open(wrote_path))
except Exception:
    wrote = {}
try:
    data = json.load(open(values_path))
except Exception:
    print("The tuner's file is not JSON. Tap Save in the tuner again."); sys.exit(1)
saved = data.get("saved")
if not saved:
    print("Save is not tapped yet. Tap Save in the tuner, then run this again."); sys.exit(1)
times = {name: when(at) for name, at in saved.get("times", {}).items()}
values = saved.get("values", {})
changed = saved.get("changed", [])
# An older tuner does not say which patterns are files: then the file's name decides.
from_files = data.get("ahap")

SKIP = {".git", ".build", "build", "DerivedData", "Pods", "Carthage", "node_modules",
        "SourcePackages", "checkouts"}
HAPTIC = {"HapticTransient": "tap", "HapticContinuous": "hold"}

def is_done(name):
    return bool(since) and name in times and times[name] <= when(since)

def find(name):
    hits = []
    for folder, folders, files in os.walk(root):
        folders[:] = [f for f in folders if f not in SKIP]
        if name + ".ahap" in files:
            hits.append(os.path.join(folder, name + ".ahap"))
    return sorted(hits)

def number(value):
    return round(float(value), 3)

def is_haptic(entry):
    return isinstance(entry, dict) and entry.get("Event", {}).get("EventType") in HAPTIC

def parameter(event, name, fallback):
    for item in event.get("EventParameters", []):
        if item.get("ParameterID") == name:
            return item.get("ParameterValue", fallback)
    return fallback

def shape(entry):
    event = entry["Event"]
    kind = HAPTIC[event["EventType"]]
    return (kind, number(event.get("Time", 0)),
            number(event.get("EventDuration", 0)) if kind == "hold" else 0,
            number(parameter(event, "HapticIntensity", 1.0)),
            number(parameter(event, "HapticSharpness", 0.5)))

def shape_of(item):
    return (item["kind"], number(item["time"]),
            number(item.get("duration", 0)) if item["kind"] == "hold" else 0,
            number(item["intensity"]), number(item["sharpness"]))

def set_parameter(event, name, value):
    items = event.setdefault("EventParameters", [])
    for item in items:
        if item.get("ParameterID") == name:
            item["ParameterValue"] = value
            return
    items.append({"ParameterID": name, "ParameterValue": value})

def fill(event, item):
    event["Time"] = number(item["time"])
    if item["kind"] == "hold":
        event["EventDuration"] = number(item["duration"])
    set_parameter(event, "HapticIntensity", number(item["intensity"]))
    set_parameter(event, "HapticSharpness", number(item["sharpness"]))

def new_entry(item):
    event = {"Time": 0, "EventType": "HapticTransient" if item["kind"] == "tap" else "HapticContinuous"}
    if item["kind"] == "hold":
        event["EventDuration"] = 0
    fill(event, item)
    return {"Event": event}

def count(items):
    taps = sum(1 for item in items if item["kind"] == "tap")
    holds = len(items) - taps
    return f"{taps} tap{'' if taps == 1 else 's'}, {holds} hold{'' if holds == 1 else 's'}"

failed = False
not_in_a_file = []
for name in sorted(values.get("haptics", {})):
    if is_done(name):
        continue
    items = sorted(values["haptics"][name], key=lambda item: item["time"])
    if from_files is not None and name not in from_files:
        if name in changed:
            not_in_a_file.append(f"  {name} (pattern in Swift code): {count(items)}")
        continue
    hits = find(name)
    if not hits:
        if from_files is not None or name in changed:
            print(f"{name}: no {name}.ahap in {root}. Not written. Give the project folder as the second argument.")
            failed = True
        continue
    if len(hits) > 1:
        print(f"{name}: {len(hits)} files have the name {name}.ahap. Not written. Give the folder of the right one:")
        for hit in hits:
            print(f"  {hit}")
        failed = True
        continue
    path = hits[0]
    shown = os.path.relpath(path, root)
    text = open(path).read()
    try:
        ahap = json.loads(text)
        pattern = ahap["Pattern"]
        old = sorted((entry for entry in pattern if is_haptic(entry)), key=lambda entry: entry["Event"].get("Time", 0))
        old_shapes = [shape(entry) for entry in old]
    except Exception:
        print(f"{shown}: this is not an AHAP pattern. Not written.")
        failed = True
        continue
    if old_shapes == [shape_of(item) for item in items]:
        print(f"{shown}: has these values already")
        continue
    if name not in times and not force:
        print(f"{shown}: the tuner in the app is too old to say when you saved {name}. Not written. "
              "Update TuneHaptics in the app, run it, and tap Save again.")
        failed = True
        continue
    file_time = datetime.fromtimestamp(os.path.getmtime(path), timezone.utc)
    if not force and file_time > times[name] and wrote.get(os.path.realpath(path)) != mark(text):
        print(f"{shown}: the file changed after you saved {name}. Not written. "
              f"To write over it, tap Save on {name} again, or run this with FORCE=1.")
        failed = True
        continue
    if [one[0] for one in old_shapes] == [item["kind"] for item in items]:
        # the same taps and holds in the same order: each event keeps its other parameters
        for entry, item in zip(old, items):
            fill(entry["Event"], item)
    else:
        first = next(index for index, entry in enumerate(pattern + [None]) if entry is None or is_haptic(entry))
        rest = [entry for entry in pattern if not is_haptic(entry)]
        before = sum(1 for entry in pattern[:first] if not is_haptic(entry))
        ahap["Pattern"] = rest[:before] + [new_entry(item) for item in items] + rest[before:]
    # the file's own indent
    indent = re.search(r'\n([ \t]+)"', text)
    if "\n" not in text.strip():
        out = json.dumps(ahap)
    else:
        out = json.dumps(ahap, indent=indent.group(1) if indent else 2)
    out += "\n" if text.endswith("\n") else ""
    with open(path, "w") as file:
        file.write(out)
    wrote[os.path.realpath(path)] = mark(out)
    with open(wrote_path, "w") as file:
        json.dump(wrote, file)
    print(f"Wrote {shown}: {count(items)}")

for name in sorted(values.get("system", {})):
    if name in changed and not is_done(name):
        pick = values["system"][name]
        strength = f", strength {number(pick.get('intensity', 1))}" if pick["kind"].startswith("impact") else ""
        not_in_a_file.append(f"  {name} (system haptic): {pick['kind']}{strength}")
for name in sorted(values.get("numbers", {})):
    if name in changed and not is_done(name):
        not_in_a_file.append(f"  {name} (number): {number(values['numbers'][name])}")
if not_in_a_file:
    print("Saved, and not in an .ahap file. Change these in your Swift code, or give them to your coding AI:")
    print("\n".join(not_in_a_file))
if data.get("unsaved"):
    print("Changed in the tuner, with no Save yet: " + ", ".join(data["unsaved"]))
sys.exit(1 if failed else 0)
WRITE
}

# The time of the Save in $VALUES, for the next wait.
saved_at() {
  python3 -I -c 'import json, sys; print((json.load(open(sys.argv[1])).get("saved") or {}).get("at", ""))' "$VALUES"
}

# What pull-values.sh said, without the lines about its own copy.
notes() {
  grep -v -e "^Copied from .*: $VALUES\$" -e "^Save tapped .* For the next wait" -e "^No new Save" \
    -e "^Changed and saved:" -e "^Saved since AFTER" -e "^Changed and NOT saved" "$NOTES" || true
}

if [ -z "${WATCH:-}" ]; then
  STATUS=0
  QUIET=1 bash "$PULL" "$BUNDLE" "$VALUES" > "$NOTES" 2>&1 || STATUS=$?
  if [ "$STATUS" -ne 0 ]; then
    cat "$NOTES" >&2
    exit "$STATUS"
  fi
  notes
  write
  exit $?
fi

echo "Waiting for Save in the tuner. Control-C stops."
AFTER="${AFTER:-$(date -u +%Y-%m-%dT%H:%M:%SZ)}"
while :; do
  STATUS=0
  QUIET=1 WAIT="${WAIT:-600}" AFTER="$AFTER" bash "$PULL" "$BUNDLE" "$VALUES" > "$NOTES" 2>&1 || STATUS=$?
  if [ "$STATUS" -eq 0 ]; then
    notes
    write || true
    AFTER="$(saved_at)"
    SINCE="$AFTER"
    echo "Waiting for the next Save."
  elif [ "$STATUS" -eq 2 ]; then
    # no Save in this wait: say only why, when the iPhone is not in reach
    notes
  else
    cat "$NOTES" >&2
    sleep 5
  fi
done
