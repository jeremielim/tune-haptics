#!/usr/bin/env python3
"""Checks an .ahap file against the limits in ios-haptics-shared/pattern-limits.md.

    python3 check_ahap.py Pattern.ahap [--kind ui|alert|texture|celebration]
                          [--beats 0,0.18] [--tolerance 0.03] [--differs-from Other.ahap]
                          [--sharpness 0,0.4]

Prints one line for each limit, then exits 0 when all pass and 1 when one fails.
The limit numbers are the row numbers in pattern-limits.md.
"""
import argparse
import json
import sys

MAX_UI_LENGTH = 0.5        # limit 1
MAX_CELEBRATION_LENGTH = 1.5   # a celebration may be longer than a UI moment
MAX_CELEBRATION_EVENTS = 8
MIN_TAP_GAP = 0.10         # limit 2
MAX_UI_EVENTS = 4          # limit 3
MIN_INTENSITY_STEP = 0.25  # limit 4
MAX_UI_HOLD = 0.3          # limit 5
RAMP_FROM_HOLD = 0.5       # limit 6: holds this long need a ramp
RAMP_START_MAX = 0.3
RAMP_MIN_TIME = 0.1
MAX_TEXTURE_TAP = 0.4      # limit 7
BEAT_TOLERANCE = 0.03
RHYTHM_TOLERANCE = 0.05
EPSILON = 1e-6


def load(path):
    with open(path) as f:
        data = json.load(f)
    events, curves = [], []
    for entry in data.get("Pattern", []):
        if "Event" in entry:
            e = entry["Event"]
            params = {p["ParameterID"]: p["ParameterValue"] for p in e.get("EventParameters", [])}
            events.append({
                "time": float(e.get("Time", 0)),
                "type": e.get("EventType"),
                "duration": float(e.get("EventDuration", 0)),
                "intensity": params.get("HapticIntensity"),
                "sharpness": params.get("HapticSharpness"),
                "attack": params.get("AttackTime"),
            })
        elif "ParameterCurve" in entry:
            c = entry["ParameterCurve"]
            curves.append({
                "id": c.get("ParameterID"),
                "time": float(c.get("Time", 0)),
                "points": [(float(p["Time"]), float(p["ParameterValue"]))
                           for p in c.get("ParameterCurveControlPoints", [])],
            })
    events.sort(key=lambda e: e["time"])
    return data, events, curves


def rhythm(events):
    """The rhythm of a pattern: the kind of each haptic event, and the gaps between starts."""
    haptic = [e for e in events if e["type"] in ("HapticTransient", "HapticContinuous")]
    kinds = ["tap" if e["type"] == "HapticTransient" else "hold" for e in haptic]
    gaps = [b["time"] - a["time"] for a, b in zip(haptic, haptic[1:])]
    return kinds, gaps


def same_rhythm(a, b):
    kinds_a, gaps_a = rhythm(a)
    kinds_b, gaps_b = rhythm(b)
    return kinds_a == kinds_b and all(abs(x - y) <= RHYTHM_TOLERANCE for x, y in zip(gaps_a, gaps_b))


def has_ramp(hold, curves):
    """True when an intensity curve starts low at the hold's start and takes time to reach its top."""
    if hold["attack"]:
        return True  # an attack time also makes a ramp; its length is not checked
    for c in curves:
        if c["id"] != "HapticIntensityControl" or not c["points"]:
            continue
        points = [(c["time"] + t, v) for t, v in c["points"]]
        first_time, first_value = points[0]
        if abs(first_time - hold["time"]) > 0.05 or first_value > RAMP_START_MAX + EPSILON:
            continue
        top = max(v for _, v in points)
        top_time = next(t for t, v in points if v == top)
        if top_time - first_time >= RAMP_MIN_TIME - EPSILON:
            return True
    return False


def check(path, kind, beats, other, sharpness=None, tolerance=BEAT_TOLERANCE):
    data, events, curves = load(path)
    results = []

    def add(name, ok, detail):
        results.append((name, ok, detail))

    haptic = [e for e in events if e["type"] in ("HapticTransient", "HapticContinuous")]
    taps = [e for e in haptic if e["type"] == "HapticTransient"]
    holds = [e for e in haptic if e["type"] == "HapticContinuous"]

    known = {"HapticTransient", "HapticContinuous", "AudioCustom", "AudioContinuous"}
    bad_types = sorted({str(e["type"]) for e in events} - known)
    values = [v for e in haptic for v in (e["intensity"], e["sharpness"]) if v is not None]
    out_of_range = [v for v in values if not 0 <= v <= 1]
    add("valid file", "Version" in data and bool(haptic) and not bad_types and not out_of_range,
        f"{len(haptic)} haptic events" + (f", unknown types {bad_types}" if bad_types else "")
        + (f", values out of 0 to 1: {out_of_range}" if out_of_range else ""))

    length = max((e["time"] + e["duration"] for e in haptic), default=0)
    max_length, max_events = {
        "ui": (MAX_UI_LENGTH, MAX_UI_EVENTS),
        "celebration": (MAX_CELEBRATION_LENGTH, MAX_CELEBRATION_EVENTS),
    }.get(kind, (None, None))
    if max_length is not None:
        add("limit 1: length", length <= max_length + EPSILON, f"{length:.2f} s, limit {max_length} s")

    if kind != "texture":
        gaps = [b["time"] - a["time"] for a, b in zip(taps, taps[1:])]
        short = [round(g, 3) for g in gaps if g < MIN_TAP_GAP - EPSILON]
        add("limit 2: tap gaps", not short, f"gaps under {MIN_TAP_GAP} s: {short}" if short else "all gaps are long enough")

    if max_events is not None:
        add("limit 3: event count", len(haptic) <= max_events, f"{len(haptic)} events, limit {max_events}")

    levels = sorted({e["intensity"] for e in taps if e["intensity"] is not None})
    close = [(a, b) for a, b in zip(levels, levels[1:]) if b - a < MIN_INTENSITY_STEP - EPSILON]
    if kind != "texture":
        add("limit 4: intensity steps", not close,
            f"steps under {MIN_INTENSITY_STEP}: {close}" if close else f"levels {levels}")

    if max_length is not None:
        long_holds = [e["duration"] for e in holds if e["duration"] > MAX_UI_HOLD + EPSILON]
        add("limit 5: hold length", not long_holds,
            f"holds over {MAX_UI_HOLD} s: {long_holds}" if long_holds else "no long hold")

    need_ramp = [e for e in holds if e["duration"] >= RAMP_FROM_HOLD - EPSILON]
    no_ramp = [e["time"] for e in need_ramp if not has_ramp(e, curves)]
    add("limit 6: ramp on long holds", not no_ramp,
        f"holds with no ramp start at {no_ramp}" if no_ramp else f"{len(need_ramp)} long holds, all ramp")

    if kind == "texture":
        strong = [e["intensity"] for e in taps if (e["intensity"] or 0) > MAX_TEXTURE_TAP + EPSILON]
        add("limit 7: texture strength", not strong,
            f"taps over {MAX_TEXTURE_TAP}: {strong}" if strong else "all taps are light")

    if beats:
        starts = [e["time"] for e in haptic]
        missed = [b for b in beats if not any(abs(b - s) <= tolerance + EPSILON for s in starts)]
        add("on the beats", not missed, f"no event at {missed}" if missed else f"an event on each of {beats}")

    if sharpness:
        low, high = sharpness
        wrong = [e["sharpness"] for e in taps if not low - EPSILON <= (e["sharpness"] or 0) <= high + EPSILON]
        add("sharpness of the taps", bool(taps) and not wrong,
            f"outside {low} to {high}: {wrong}" if wrong else f"all in {low} to {high}")

    if other:
        _, other_events, _ = load(other)
        add("rhythm differs", not same_rhythm(events, other_events),
            f"compared with {other}: {rhythm(events)} and {rhythm(other_events)}")

    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("file")
    parser.add_argument("--kind", choices=["ui", "alert", "texture", "celebration"], default="ui")
    parser.add_argument("--beats", help="times of the sound's beats in seconds, with commas: 0,0.18")
    parser.add_argument("--tolerance", type=float, default=BEAT_TOLERANCE,
                        help="how far an event can be from its beat, in seconds")
    parser.add_argument("--differs-from", dest="other", help="another .ahap file that must have a different rhythm")
    parser.add_argument("--sharpness", help="the range that each tap's sharpness must be in: 0,0.4")
    args = parser.parse_args()
    sharpness = [float(v) for v in args.sharpness.split(",")] if args.sharpness else None
    beats = [float(b) for b in args.beats.split(",")] if args.beats else []
    try:
        results = check(args.file, args.kind, beats, args.other, sharpness, args.tolerance)
    except (OSError, ValueError, KeyError, TypeError) as error:
        print(f"FAIL  valid file: cannot read {args.file}: {error}")
        return 1
    for name, ok, detail in results:
        print(f"{'pass' if ok else 'FAIL'}  {name}: {detail}")
    return 0 if all(ok for _, ok, _ in results) else 1


if __name__ == "__main__":
    sys.exit(main())
