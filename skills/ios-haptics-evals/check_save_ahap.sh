#!/bin/bash
# Checks the tuner's save-ahap.sh with a stand-in for xcrun: no iPhone and no Simulator are
# needed. The script must write the saved taps and holds into the right .ahap file, keep
# the rest of the file, and never write over work it can't be sure about.
# Run from any folder: sh skills/ios-haptics-evals/check_save_ahap.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
save="$here/../../Tools/save-ahap.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin"

# The stand-in: one iPhone, "A", with the file $FAKE/phone.json.
cat > "$work/bin/xcrun" <<'FAKE'
#!/bin/bash
case "$1 $2 $3" in
  "devicectl list devices")
    printf '{"result":{"devices":[{"identifier":"A","hardwareProperties":{"reality":"physical","platform":"iOS"},"deviceProperties":{"name":"Test iPhone"},"connectionProperties":{"pairingState":"paired","lastConnectionDate":"2026-01-01T00:00:00Z"}}]}}' > "$5"; exit 0 ;;
  "devicectl device copy")
    while [ $# -gt 0 ]; do
      case "$1" in --destination) out="$2" ;; esac
      shift
    done
    [ -f "$FAKE/phone.json" ] || exit 1
    cp "$FAKE/phone.json" "$out"; exit 0 ;;
esac
exit 1
FAKE
chmod +x "$work/bin/xcrun"

# project : a new project folder with like.ahap (3 taps and a hold, a sound, a curve)
project() {
  rm -rf "$work/app"; mkdir -p "$work/app/Haptics" "$work/app/DerivedData/Build"
  cat > "$work/app/Haptics/like.ahap" <<'AHAP'
{
    "Version": 1.0,
    "Metadata": {"Project": "Posts"},
    "Pattern": [
        {"Event": {"Time": 0, "EventType": "AudioCustom", "EventWaveformPath": "like.wav"}},
        {"Event": {"Time": 0.0, "EventType": "HapticTransient", "EventParameters": [
            {"ParameterID": "HapticIntensity", "ParameterValue": 0.6},
            {"ParameterID": "HapticSharpness", "ParameterValue": 0.3}]}},
        {"Event": {"Time": 0.12, "EventType": "HapticTransient", "EventParameters": [
            {"ParameterID": "HapticIntensity", "ParameterValue": 0.8},
            {"ParameterID": "HapticSharpness", "ParameterValue": 0.5}]}},
        {"Event": {"Time": 0.28, "EventType": "HapticContinuous", "EventDuration": 0.08, "EventParameters": [
            {"ParameterID": "HapticIntensity", "ParameterValue": 0.5},
            {"ParameterID": "HapticSharpness", "ParameterValue": 0.2},
            {"ParameterID": "AttackTime", "ParameterValue": 0.01}]}},
        {"ParameterCurve": {"ParameterID": "HapticIntensityControl", "Time": 0.28,
            "ParameterCurveControlPoints": [{"Time": 0, "ParameterValue": 1}, {"Time": 0.08, "ParameterValue": 0}]}}
    ]
}
AHAP
  # a built copy is not the developer's file
  cp "$work/app/Haptics/like.ahap" "$work/app/DerivedData/Build/like.ahap"
  touch -t 202601010000 "$work/app/Haptics/like.ahap"
}

# phone <saved at> <changed, JSON list> <haptics, JSON> [system, JSON] [numbers, JSON] [ahap, JSON list] [times, JSON]
phone() {
  local system="${4:-}" numbers="${5:-}" ahap="${6:-}" times="${7:-}"
  [ -n "$system" ] || system='{}'
  [ -n "$numbers" ] || numbers='{}'
  [ -n "$ahap" ] || ahap='["like"]'
  # with no times, every name has the time of the last Save
  [ -n "$times" ] || times=$(python3 -I -c 'import json, sys; print(json.dumps({n: sys.argv[1] for t in sys.argv[2:] for n in json.loads(t)}))' "$1" "$3" "$system" "$numbers")
  printf '{"app":"com.example.app","ahap":%s,"wroteAt":"%s","saved":{"at":"%s","times":%s,"changed":%s,"values":{"haptics":%s,"system":%s,"numbers":%s}},"draft":{},"unsaved":[]}' \
    "$ahap" "$1" "$1" "$times" "$2" "$3" "$system" "$numbers" > "$work/phone.json"
}
tap() { printf '{"kind":"tap","time":%s,"duration":0,"intensity":%s,"sharpness":%s}' "$1" "$2" "$3"; }
hold() { printf '{"kind":"hold","time":%s,"duration":%s,"intensity":%s,"sharpness":%s}' "$1" "$2" "$3" "$4"; }
take="{\"like\":[$(tap 0 0.55 0.57),$(tap 0.49 0.66 0.77),$(tap 1.34 0.86 0.9)]}"
same_kinds="{\"like\":[$(tap 0 1 1),$(tap 0.2 0.7 0.4),$(hold 0.4 0.5 0.3 0.1)]}"

failures=0
# expect pass|fail "name" "text the output must have" [VAR=value ...]
expect() {
  want=$1; name=$2; text=$3; shift 3
  if output=$(env PATH="$work/bin:$PATH" FAKE="$work" "$@" bash "$save" com.example.app "$work/app" 2>&1); then got=pass; else got=fail; fi
  if [ "$got" != "$want" ]; then
    echo "WRONG $name: wanted $want, got $got"; echo "$output"; failures=$((failures + 1))
  elif ! printf '%s' "$output" | grep -qF -- "$text"; then
    echo "WRONG $name: the output does not have \"$text\""; echo "$output"; failures=$((failures + 1))
  else
    echo "ok    $name ($got)"
  fi
}
# file "name" <python that must be true, with `ahap`, `haptics`, `text`>
file() {
  if python3 -I - "$work/app/Haptics/like.ahap" "$2" <<'PY'
import json, sys
text = open(sys.argv[1]).read()
ahap = json.loads(text)
haptics = [e["Event"] for e in ahap["Pattern"] if e.get("Event", {}).get("EventType", "").startswith("Haptic")]
def values(event):
    return {p["ParameterID"]: p["ParameterValue"] for p in event["EventParameters"]}
sys.exit(0 if eval(sys.argv[2]) else 1)
PY
  then echo "ok    $1"; else echo "WRONG $1"; failures=$((failures + 1)); fi
}

project; phone 2099-01-01T00:00:00Z '["like"]' "$take"
expect pass "a new take: written" "Wrote Haptics/like.ahap: 3 taps, 0 holds"
file "a new take: the taps, with the exact values" '[(e["Time"], values(e)["HapticIntensity"], values(e)["HapticSharpness"]) for e in haptics] == [(0, 0.55, 0.57), (0.49, 0.66, 0.77), (1.34, 0.86, 0.9)]'
file "a new take: the hold is gone" 'all(e["EventType"] == "HapticTransient" for e in haptics)'
file "the sound, the curve and Metadata stay" 'ahap["Metadata"] == {"Project": "Posts"} and ahap["Pattern"][0]["Event"]["EventType"] == "AudioCustom" and "ParameterCurve" in ahap["Pattern"][-1]'
file "the file keeps its indent" '"\n    \"Version\"" in text and text.endswith("}\n")'
file "the built copy does not count as a second file" 'True'
expect pass "the same Save again: nothing to write" "has these values already"

project; phone 2099-01-01T00:00:00Z '["like"]' "$same_kinds"
expect pass "the same taps and holds: written" "Wrote Haptics/like.ahap: 2 taps, 1 hold"
file "the same taps and holds: new values" '[e["Time"] for e in haptics] == [0, 0.2, 0.4] and haptics[2]["EventDuration"] == 0.5 and values(haptics[2])["HapticIntensity"] == 0.3'
file "the same taps and holds: an event keeps its other parameters" 'values(haptics[2])["AttackTime"] == 0.01'

project; phone 2000-01-01T00:00:00Z '["like"]' "$take"
expect fail "the file changed after Save: not written" "the file changed after you saved like"
file "the file changed after Save: the file is as it was" 'len(haptics) == 3 and haptics[2]["EventType"] == "HapticContinuous"'
expect pass "FORCE writes over it" "Wrote Haptics/like.ahap" FORCE=1

# like was saved, then the file was changed on the Mac, then another haptic was saved
project; phone 2099-01-01T00:00:00.000Z '["like","bookmark"]' "$take" '{"bookmark":{"kind":"success","intensity":1}}' "" "" '{"like":"2020-01-01T00:00:00.000Z","bookmark":"2099-01-01T00:00:00.000Z"}'
expect fail "a later Save of another haptic: like is not written over" "the file changed after you saved like"
file "a later Save of another haptic: the Mac's change stays" 'len(haptics) == 3 and values(haptics[0])["HapticIntensity"] == 0.6'
expect pass "with AFTER: only what was saved since" "bookmark (system haptic): success" AFTER=2098-01-01T00:00:00Z
file "with AFTER: like stays" 'len(haptics) == 3'

project; phone 2099-01-01T00:00:00Z '["like"]' "$take" "" "" "" '{}'
expect fail "an old tuner with no Save times: not written" "Update TuneHaptics in the app"
file "an old tuner with no Save times: the file is as it was" 'len(haptics) == 3'

# WATCH: one Save, then another half a second later, before the script wrote the first one.
project; phone 2098-01-01T00:00:00.200Z '["like"]' "$same_kinds"
env PATH="$work/bin:$PATH" FAKE="$work" WATCH=1 WAIT=2 EVERY=1 bash "$save" com.example.app "$work/app" > "$work/watch.log" 2>&1 &
watch=$!
sleep 4
# the file is newer than any Save now, but it is what the script wrote
touch -t 209912310000 "$work/app/Haptics/like.ahap"
phone 2098-01-01T00:00:00.700Z '["like"]' "$take"
sleep 4
file "WATCH: a second Save in the same second is written" 'len(haptics) == 3 and haptics[2]["Time"] == 1.34'
# now the person changes it on the Mac, and saves another haptic
sed 's/0\.55/0.83/' "$work/app/Haptics/like.ahap" > "$work/edit"; cat "$work/edit" > "$work/app/Haptics/like.ahap"
phone 2099-01-01T00:00:00.000Z '["like","bookmark"]' "$take" '{"bookmark":{"kind":"success","intensity":1}}' "" "" '{"like":"2098-01-01T00:00:00.700Z","bookmark":"2099-01-01T00:00:00.000Z"}'
sleep 4
kill "$watch" 2>/dev/null; wait "$watch" 2>/dev/null
file "WATCH: a Save of another haptic keeps the Mac's change" 'values(haptics[0])["HapticIntensity"] == 0.83'
if grep -q "bookmark (system haptic): success" "$work/watch.log"; then echo "ok    WATCH: it names the other haptic"; else echo "WRONG WATCH: it does not name the other haptic"; cat "$work/watch.log"; failures=$((failures + 1)); fi

project; mkdir -p "$work/app/Old"; cp "$work/app/Haptics/like.ahap" "$work/app/Old/like.ahap"
phone 2099-01-01T00:00:00Z '["like"]' "$take"
expect fail "two files with the name: not written" "2 files have the name like.ahap"

project; rm "$work/app/Haptics/like.ahap"
expect fail "no file: says so" "no like.ahap in"

project; phone 2099-01-01T00:00:00Z '["bookmark","knock","landGap"]' "{\"knock\":[$(tap 0 1 1)]}" '{"bookmark":{"kind":"impactLight","intensity":0.7}}' '{"landGap":0.13}'
expect pass "a system haptic is named, with its value" "bookmark (system haptic): impactLight, strength 0.7"
expect pass "a number is named, with its value" "landGap (number): 0.13"
expect pass "a pattern in Swift code is named" "knock (pattern in Swift code): 1 tap, 0 holds"

printf '{"app":"com.example.app","draft":{},"unsaved":["like"]}' > "$work/phone.json"
expect fail "no Save yet: stop" "Save is not tapped yet"
rm "$work/phone.json"
expect fail "the iPhone is not in reach: stop" "Could not read the tuner's file on Test iPhone"

if [ "$failures" -eq 0 ]; then echo "Save: the right .ahap file, and the rest of it stays"; else echo "$failures save checks are wrong."; exit 1; fi
