#!/usr/bin/env python3
"""Checks the Swift files an agent wrote for one eval case.

    python3 check_swift.py OUT_DIR [--baseline FIXTURE_DIR]
        [--max-new-sites N] [--min-new-sites N]
        [--require REGEX]... [--forbid REGEX]... [--one-home]

A "site" is one place that plays a haptic: a `.sensoryFeedback(` or `.haptic(`
modifier, a feedback generator call, or a pattern play. With --baseline, only
the sites that the fixture did not have are counted.

--require and --forbid search all Swift files in OUT_DIR, with comments removed.
--one-home passes when one file at most names a feedback kind (`.success`,
`UIImpactFeedbackGenerator`, ...). That file is the home.

This is a text search, not a Swift parser. It can be wrong on unusual code.
Read a failed case before you trust the result.
"""
import argparse
import pathlib
import re
import sys

SITE = re.compile(
    r"\.sensoryFeedback\s*\(|(?<!\bself)\.haptic\s*\(|\.impactOccurred\s*\(|\.notificationOccurred\s*\("
    r"|\.selectionChanged\s*\(|\.playPattern\s*\(|PatternPlayer\.shared\.play\s*\(|\.makePlayer\s*\("
)
# `self.haptic(` is not a site: it is one helper in the home that calls the other.
# A definition is not a site: `func haptic(` in the home, or the player's own body.
DEFINITION = re.compile(r"func\s+(haptic|play)\s*[<(]")
KIND = re.compile(
    r"UI(Impact|Notification|Selection|Canvas)FeedbackGenerator"
    r"|sensoryFeedback\s*\(\s*\.(success|warning|error|selection|impact|alignment|pathComplete)"
    r"|SensoryFeedback\b|CHHapticEngine"
)
COMMENT = re.compile(r"//[^\n]*|/\*.*?\*/", re.S)


def swift_files(folder):
    return sorted(p for p in pathlib.Path(folder).rglob("*.swift"))


def read(path):
    return COMMENT.sub("", path.read_text(errors="replace"))


def count_sites(folder):
    total = 0
    for path in swift_files(folder):
        for line in read(path).splitlines():
            if DEFINITION.search(line):
                continue
            total += len(SITE.findall(line))
    return total


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("out")
    parser.add_argument("--baseline")
    parser.add_argument("--max-new-sites", type=int)
    parser.add_argument("--min-new-sites", type=int)
    parser.add_argument("--require", action="append", default=[])
    parser.add_argument("--forbid", action="append", default=[])
    parser.add_argument("--one-home", action="store_true")
    args = parser.parse_args()

    files = swift_files(args.out)
    if not files:
        print(f"FAIL  no Swift files in {args.out}")
        return 1
    text = "\n".join(read(p) for p in files)
    results = []

    new_sites = count_sites(args.out) - (count_sites(args.baseline) if args.baseline else 0)
    if args.max_new_sites is not None:
        results.append((f"at most {args.max_new_sites} new sites", new_sites <= args.max_new_sites, f"{new_sites} new"))
    if args.min_new_sites is not None:
        results.append((f"at least {args.min_new_sites} new sites", new_sites >= args.min_new_sites, f"{new_sites} new"))
    for pattern in args.require:
        results.append((f"has /{pattern}/", re.search(pattern, text, re.S) is not None, ""))
    for pattern in args.forbid:
        found = re.search(pattern, text, re.S)
        results.append((f"no /{pattern}/", found is None, f"found: {found.group(0)[:60]!r}" if found else ""))
    if args.one_home:
        homes = [p.name for p in files if KIND.search(read(p))]
        results.append(("one home", len(homes) <= 1, f"feedback kinds are named in: {homes}"))

    for name, ok, detail in results:
        print(f"{'pass' if ok else 'FAIL'}  {name}" + (f": {detail}" if detail else ""))
    return 0 if all(ok for _, ok, _ in results) else 1


if __name__ == "__main__":
    sys.exit(main())
