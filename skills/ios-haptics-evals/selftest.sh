#!/bin/sh
# Checks the checkers: each good sample must pass and each bad sample must fail.
# Run: sh skills/ios-haptics-evals/selftest.sh
cd "$(dirname "$0")" || exit 1
failures=0
expect() {  # expect pass|fail "name" command...
    want=$1; name=$2; shift 2
    if "$@" >/dev/null 2>&1; then got=pass; else got=fail; fi
    if [ "$got" = "$want" ]; then echo "ok    $name ($got)"; else echo "WRONG $name: wanted $want, got $got"; failures=$((failures + 1)); fi
}
expect pass "coin pattern, on the beats"        python3 check_ahap.py selftest/coin-good.ahap --kind ui --beats 0,0.24
expect fail "coin pattern, wrong beats"         python3 check_ahap.py selftest/coin-good.ahap --kind ui --beats 0,0.40
expect fail "1 s buzz as a UI haptic"           python3 check_ahap.py selftest/buzz-bad.ahap --kind ui
expect fail "1 s buzz with no ramp, as an alert" python3 check_ahap.py selftest/buzz-bad.ahap --kind alert
expect fail "5 close taps"                      python3 check_ahap.py selftest/rattle-bad.ahap --kind ui
expect pass "long hold with a ramp, as an alert" python3 check_ahap.py selftest/alarm-good.ahap --kind alert
expect fail "same rhythm as itself"             python3 check_ahap.py selftest/coin-good.ahap --differs-from selftest/coin-good.ahap
expect pass "rhythm differs from the rattle"    python3 check_ahap.py selftest/coin-good.ahap --differs-from selftest/rattle-bad.ahap
expect pass "drop pattern, on the sound's hits"  python3 check_ahap.py selftest/drop-good.ahap --kind ui --beats 0,0.352,0.483 --tolerance 0.015
expect fail "drop pattern, from the picture only" python3 check_ahap.py selftest/drop-picture-bad.ahap --kind ui --beats 0,0.352,0.483 --tolerance 0.015

expect pass "a celebration of 0.9 s"             python3 check_ahap.py selftest/goal-good.ahap --kind celebration
expect fail "the same pattern as a UI haptic"    python3 check_ahap.py selftest/goal-good.ahap --kind ui
expect fail "1 s buzz as a celebration"          python3 check_ahap.py selftest/buzz-bad.ahap --kind celebration
expect pass "taps in a sharpness range"          python3 check_ahap.py selftest/goal-good.ahap --kind celebration --sharpness 0.3,0.5
expect fail "taps too crisp for a soft thing"    python3 check_ahap.py selftest/goal-good.ahap --kind celebration --sharpness 0,0.3

expect pass "payment: system success from the result" python3 check_swift.py selftest/payment-good --baseline fixtures/checkout --min-new-sites 1 --max-new-sites 2 --require '\.success' --forbid 'CHHapticEngine' --forbid '\.heavy'
expect fail "payment: heavy impact from the tap"      python3 check_swift.py selftest/payment-bad --baseline fixtures/checkout --min-new-sites 1 --max-new-sites 2 --require '\.success' --forbid 'CHHapticEngine' --forbid '\.heavy'
expect pass "drafts: one home"                        python3 check_swift.py selftest/drafts-good --baseline fixtures/drafts --min-new-sites 1 --max-new-sites 1 --one-home
expect fail "drafts: a third direct call"             python3 check_swift.py selftest/drafts-bad --baseline fixtures/drafts --min-new-sites 1 --max-new-sites 1 --one-home
expect pass "dial: one site, and a helper in the home"  python3 check_swift.py selftest/dial-good --baseline fixtures/dial --min-new-sites 1 --max-new-sites 1 --require '\.selection'
expect fail "dial: two sites"                         python3 check_swift.py selftest/dial-bad --baseline fixtures/dial --min-new-sites 1 --max-new-sites 1 --require '\.selection'
expect pass "feed: nothing added"                     python3 check_swift.py fixtures/feed --baseline fixtures/feed --max-new-sites 0

sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
for d in selftest/payment-good selftest/drafts-good; do
    expect pass "$d compiles" xcrun swiftc -typecheck -sdk "$sdk" -target arm64-apple-ios17.0-simulator "$d"/*.swift
done
[ "$failures" -eq 0 ] && echo "All checker tests are right." || { echo "$failures checker tests are wrong."; exit 1; }
