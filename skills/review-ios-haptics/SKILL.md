---
name: review-ios-haptics
description: Reviews the haptics in an iOS app, screen or flow, read-only. Use when asked to review, audit or check haptics, to find where haptics are missing or wrong, to say which haptics fit a video or a screen recording, or when asked to add haptics to many things at once ("every button", "this screen", "make the app feel better"). For one named moment or one control use add-ios-haptics. iOS only.
---

# Review iOS haptics

A review changes no file, also when the request says "add": the right answer to a wide request is mostly removals, so the person chooses from the list first.

Read [`shared/rules.md`](shared/rules.md) first.

**With a video or a screen recording**, follow [`shared/video.md`](shared/video.md) to find the moments. With the code too, use both: the video shows the contact, and the code shows the cause and the line. With no code, skip steps 2 and 3: reply with the table in step 4 of `video.md`, say that you did not read code, say that you cannot feel and that the Simulator plays no haptics, and ask which rows to do.

## 1. List the moments and the sites

- Find every moment in scope. Give each one a verdict from "Verdicts" in `rules.md`, with a one-line reason.
- Find every site: `.sensoryFeedback`, `UIFeedbackGenerator` and its subclasses, `CHHapticEngine` and its players, `.ahap` files, `AudioServicesPlaySystemSound`, and the app's own haptic home if it has one.

## 2. Check each site

Check each site against these, in order:

1. Its moment's verdict. A site on a moment with the verdict *none* is a finding.
2. "System feedback" in `rules.md`: the right feedback for the meaning, the weight and the strength for how often.
3. "Wiring" in `rules.md`: one home, fire at contact, prepare, sound and feel, a visible twin, a switch for custom patterns.
4. Each row of "Checks" in `rules.md`.
5. For a custom pattern: [`shared/pattern-limits.md`](shared/pattern-limits.md), and [`shared/materials.md`](shared/materials.md) for a feel that does not match the look, the sound or the app's style.

Each moment with the verdict *Haptic* and no site is a `LOW` finding.

Then apply "A preference is not a finding" in `rules.md`. Remove each finding that is a deliberate convention.

**Done when** each site is a finding or is kept, and each *Haptic* moment with no site is a finding.

## 3. Write the report

### Evidence

Every finding names `path/to/file.swift:line` and shows the code that is there now. A finding about a moment with no haptic names the line where the moment happens.

One root cause is one finding. List every location in the same row: a missing home is one row, not one row for each site.

### Severity

| Severity | The haptic | Examples |
| --- | --- | --- |
| `HIGH` | Tells the person a wrong thing, or harms a different feature | A feedback used against its meaning. A haptic with no cause from the person. A second haptic on a standard control. A haptic that gets into a recording. A buzz of 0.5 s or more on a UI moment. A haptic that is the only signal of an outcome. Code that can crash on hardware with no haptics. |
| `MEDIUM` | Says the right thing in a wrong way | It fires before or after contact. A round, soft thing has a crisp click. It is too strong for how often it happens. One event has two feels. It plays on plain taps or on navigation. A custom pattern is outside the limits, and no comment or note says it was tuned on purpose. An API that plays nothing on iPhone. A custom pattern with no switch. |
| `LOW` | Is right, and the code or the coverage can be better | A site that is not in the home. A moment that earns a haptic and has none. |

A missing haptic is never above `LOW`.

### Format

**Scope.** One line: what you read, how many sites you found, and what you did not read.

**Start here.** The three findings to do first, each with its row number and one line that says what gets better for the person. Choose the findings with the most effect for the least change.

**Findings.** One table, ordered by severity. In one severity, order by "Prefer the cheaper fix" in `rules.md`: a removal comes before a correction, and a correction before an addition. At most 10 rows. Do not add rows to reach 10. With more than 10 findings, write one line under the table: how many you left out, and their severities.

| # | Severity | Do | Location | Now | Change | Why |
| --- | --- | --- | --- | --- | --- | --- |

- `Do` is one word: Remove, Replace, Move, Fix or Add.
- `Now` and `Change` are code, or one short line.
- `Why` names the rule and says what the person notices.

**Cut.** For a wide request ("every button"), the moments that get no haptic, each with its reason.

**Kept.** The sites that are right, one line each.

**Not verified.** You cannot feel, and the Simulator plays no haptics, so each finding needs a real iPhone to confirm. Also list each thing you could not check from the code, such as a standard control's own haptic.

End with one question: which rows to do. Then stop. When the person picks rows, do them with `add-ios-haptics`, and a custom pattern with `design-haptic-pattern`. If the person wants to feel or polish the picked rows on their iPhone, `add-ios-haptics` has a tuner for that.

With no findings, write "No haptic findings", then **Kept** and **Not verified**.
