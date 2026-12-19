#!/bin/bash
# Checks the tuner's pull-values.sh with a stand-in for xcrun: no iPhone and no Simulator
# are needed. The script must never give a Simulator's values, or another iPhone's, as the
# person's tuning.
# Run from any folder: sh skills/ios-haptics-evals/check_pull_values.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
pull="$here/../ios-haptics-shared/tuner/pull-values.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin" "$work/sim/Documents"

# The stand-in. FAKE_LIST=fail makes the device list fail. An iPhone is in reach when
# $FAKE/phone-<identifier>.json is there. The Simulator's container is $FAKE/sim.
cat > "$work/bin/xcrun" <<'FAKE'
#!/bin/bash
case "$1 $2 $3" in
  "devicectl list devices")
    [ "${FAKE_LIST:-}" = fail ] && exit 1
    cp "$FAKE/devices.json" "$5"; exit 0 ;;
  "devicectl device copy")
    while [ $# -gt 0 ]; do
      case "$1" in
        --device) id="$2" ;;
        --destination) out="$2" ;;
      esac
      shift
    done
    [ -f "$FAKE/phone-$id.json" ] || exit 1
    cp "$FAKE/phone-$id.json" "$out"; exit 0 ;;
  "simctl get_app_container "*)
    echo "$FAKE/sim"; exit 0 ;;
esac
exit 1
FAKE
chmod +x "$work/bin/xcrun"

phone() {  # phone <identifier> <name> <last connection>
  printf '{"identifier":"%s","hardwareProperties":{"reality":"physical","platform":"iOS"},"deviceProperties":{"name":"%s"},"connectionProperties":{"pairingState":"paired","lastConnectionDate":"%s"}}' "$1" "$2" "$3"
}
devices() {  # devices <phone JSON, with commas>
  printf '{"result":{"devices":[%s]}}' "$1" > "$work/devices.json"
}
values() {  # values <where> [saved at] : a saved file that names where it is from
  printf '{"app":"%s","wroteAt":"2026-01-01T00:00:00Z","saved":{"at":"%s","times":{"like":"%s","sent":"2025-01-01T00:00:00.000Z"},"changed":["like","sent"],"values":{}},"draft":{},"unsaved":["bookmark"]}' "$1" "${2:-2026-01-01T00:00:00Z}" "${2:-2026-01-01T00:00:00Z}"
}
values simulator > "$work/sim/Documents/tune-haptics.json"

failures=0
# expect pass|fail "name" "text the output must have" [VAR=value ...]
expect() {
  want=$1; name=$2; text=$3; shift 3
  rm -f "$work/out.json"
  if output=$(env PATH="$work/bin:$PATH" FAKE="$work" "$@" bash "$pull" com.example.app "$work/out.json" 2>&1); then got=pass; else got=fail; fi
  if [ "$got" != "$want" ]; then
    echo "WRONG $name: wanted $want, got $got"; failures=$((failures + 1))
  elif ! printf '%s' "$output" | grep -qF -- "$text"; then
    echo "WRONG $name: the output does not have \"$text\""; failures=$((failures + 1))
  elif [ "$want" = fail ] && [ -f "$work/out.json" ]; then
    echo "WRONG $name: it failed, and it still wrote values"; failures=$((failures + 1))
  else
    echo "ok    $name ($got)"
  fi
}
from() {  # from "name" <where> : the values that came out are from there
  if grep -qF "\"app\":\"$2\"" "$work/out.json" 2>/dev/null; then echo "ok    $1"; else echo "WRONG $1: the values are not from $2"; failures=$((failures + 1)); fi
}

devices ""
expect fail "no device list: stop, no Simulator in its place" "Could not get the list of iPhones" FAKE_LIST=fail
expect pass "no device list, Simulator asked for" "Copied from the Simulator" FAKE_LIST=fail SIMULATOR=ABC
expect pass "Xcode knows no iPhone: the Simulator" "Copied from the Simulator"

devices "$(phone A "Old iPhone" 2026-01-01T00:00:00Z),$(phone B "New iPhone" 2026-02-01T00:00:00Z)"
expect fail "iPhones known, none in reach: stop" "No copy."
values A > "$work/phone-A.json"; values B > "$work/phone-B.json"
expect pass "two iPhones with the same Save time: the other one is named" "DEVICE=A"
from "two iPhones with the same Save time: values from the last connection" B
values A 2026-01-01T00:05:00.000Z > "$work/phone-A.json"
expect pass "two iPhones: the newest Save, not the last connection" "New iPhone: an older Save"
from "two iPhones: values from the newest Save" A
printf '{"app":"B","wroteAt":"2026-03-01T00:00:00Z","draft":{},"unsaved":["like"]}' > "$work/phone-B.json"
expect pass "two iPhones: one has no Save" "New iPhone: no Save on it"
from "two iPhones: values from the one with a Save" A
rm "$work/phone-B.json"
expect pass "two iPhones: one is not in reach, and it says so" "New iPhone: could not read it"
values A > "$work/phone-A.json"; values B > "$work/phone-B.json"
expect pass "DEVICE picks the other iPhone" "Copied from A" DEVICE=A
from "DEVICE: values from that iPhone" A
expect fail "DEVICE not in reach: stop, no other iPhone in its place" "No copy." DEVICE=C

# What the file says
expect pass "the changed names" "Changed and saved: like" DEVICE=A
expect pass "with AFTER: only the names saved since" "write only these: like" DEVICE=A AFTER=2025-06-01T00:00:00Z
expect pass "the names that wait for Save" "NOT saved, do not write these: bookmark" DEVICE=A
printf '{"app":"A","draft":{},"unsaved":["like"]}' > "$work/phone-A.json"
expect pass "no Save yet" "Save is NOT tapped yet" DEVICE=A

# WAIT
values A > "$work/phone-A.json"
expect fail "WAIT: an old Save is not new" "No new Save in 1 s" WAIT=1 EVERY=1
expect pass "WAIT with AFTER: a Save made while the AI worked" "AFTER=2026-01-01T00:00:00Z" WAIT=1 EVERY=1 AFTER=2025-12-31T23:59:59Z
expect fail "WAIT with AFTER: the same Save does not come twice" "No new Save" WAIT=1 EVERY=1 AFTER=2026-01-01T00:00:00Z
values A 2026-01-01T00:00:00.700Z > "$work/phone-A.json"
expect pass "WAIT with AFTER: a second Save in the same second" "AFTER=2026-01-01T00:00:00.700Z" WAIT=1 EVERY=1 AFTER=2026-01-01T00:00:00.200Z
values A 2026-01-01T00:00:09.000Z > "$work/phone-A.json"; values B 2026-01-01T00:00:05.000Z > "$work/phone-B.json"
expect pass "WAIT: two iPhones with a new Save: the newest" "Copied from Old iPhone" WAIT=1 EVERY=1 AFTER=2026-01-01T00:00:01Z
values A > "$work/phone-A.json"; values B > "$work/phone-B.json"
( sleep 2; values A 2099-01-01T00:00:00Z > "$work/new"; mv "$work/new" "$work/phone-A.json" ) &
expect pass "WAIT: Save on the iPhone that connected first" "Copied from Old iPhone" WAIT=20 EVERY=1
from "WAIT: values from the iPhone with the new Save" A
wait
rm "$work/phone-A.json" "$work/phone-B.json"
( sleep 2; values B 2099-01-01T00:00:00Z > "$work/new"; mv "$work/new" "$work/phone-B.json" ) &
expect pass "WAIT: an iPhone that comes in reach later" "Copied from New iPhone" WAIT=20 EVERY=1
wait

if [ "$failures" -eq 0 ]; then echo "Pull: the right iPhone, and no Simulator by accident"; else echo "$failures pull checks are wrong."; exit 1; fi
