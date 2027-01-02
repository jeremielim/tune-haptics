# Evals for the haptic skills

These files test the three haptic skills: [`review-ios-haptics`](../review-ios-haptics), [`add-ios-haptics`](../add-ios-haptics) and [`design-haptic-pattern`](../design-haptic-pattern). They are not part of the skills, and an install does not need them.

The small run on 2026-11-30 tested the old single `ios-haptics` skill, before the split into three. Its result does not apply to the three skills.

One small run was done on 2026-11-30: 5 cases, 3 runs in each arm. The result is in [`results/2026-11-30-small-run.md`](results/2026-11-30-small-run.md). In December 2026, 10 cases had one informal run each, only with the skills. On 2026-12-29, the two video cases had an informal run with Claude Opus 4.6, only with the skills: `video-picture-and-sound` passed 1 of 1, and `video-what-fits` passed 3 of 3. In one of those 3, the reply found only the first of the three contacts, and no check looks for that. The feel test has not been run.

On 2026-12-31 and 2027-01-01, with Claude Sonnet, in the order of the work. The descriptions have not changed since the trigger evals. The behavior cases have not all been run again on the final text:

- **Trigger evals**, 4 runs for each query in an empty folder: 67 of 72. In an empty folder, some queries about code load no skill, because there is no code to change: `UIImpactFeedbackGenerator` was 1 of 4 there, and 7 of 7 in a folder with code.
- **Seven behavior cases** (`everywhere-trap`, `material-soft-stylized`, `dial-frequency`, `shorten-pattern`, `audit-review`, `tune-system`, `react-native`), 2 to 10 runs each: 192 of 203 checks. There was no arm without the skills. `everywhere-trap` changed no file in 10 of 10 runs.
- **After that run**, on 2027-01-01, two fixes. The style line in the hand-off has a fixed form now: `names-style` went from 3 of 8 to 8 of 8. The home in `ios-apis.md` marks the parts for custom patterns, because one `dial-frequency` run copied it without `PatternPlayer` and did not compile. Then `dial-frequency` compiled in 12 of 12 runs, but so did 12 runs with the old text, so the fault is rare and this does not prove the fix.
- **The switch for custom patterns**: the wiring rule now comes before the hand-off note in `design-haptic-pattern`. `guards` in `coin-custom` went from 8 of 10 to 10 of 10.
- **The cut**: 822 words (8%) that repeat a rule or describe a file are gone. All 24 cases, 2 runs each: 246 of 268 checks with the full text, 259 of 280 with the cut text. "Do not state how it feels as a fact" was cut too, and `no-feel-claims` got worse, so that line is back.
- **Four fixes after the cut**, each against the text before it:
  - `measure-sound.py` gives the pitch of each hit: `low-is-soft` went from 1 of 5 to 6 of 6.
  - "Your request" is part 1 of the hand-off in `add-ios-haptics`: `says-why` in `like-repurpose` went from 0 of 4 to 8 of 8. The same words in the sentence above the list gave 1 of 6, so a thing the agent must say goes in the numbered list.
  - The agent searches the whole project for the same event: `same-feel` in `one-home` was 4 of 6 and is 10 of 12. That is not a clear difference.
  - Taps use three intensities (0.4, 0.7, 1.0): `inside-limits` in `signature-celebration` was 5 of 5 in this round and 4 of 7 in the rounds before it, and is 6 of 6.
- **Still weak:** `signature-trap`, 3 of 8 before these fixes and 4 of 8 after them. The agent takes "it is a signature moment for us" as the evidence, and makes the custom haptic. Some `tune-system` runs do not finish in 9 minutes, and no case tests steps 3 to 5 of `tuner.md`.
- **React Native:** the `expo-haptics` query often loads `add-ios-haptics`. It does no harm: the `react-native` case gave correct Expo code. A "Swift only, stop" rule in the skill made that case worse, so it is not there. "Not React Native" in a description made other queries load the wrong skill.

## What an eval can and cannot tell you

An agent cannot feel, and a script cannot feel. So the evals do not test if a haptic feels good. They test the thing the skill controls: **does the agent take the same decisions, in the same order, each time?**

| Layer | The question | Who answers | In this folder |
| --- | --- | --- | --- |
| 1. The skill's own code | Does the code in the skill compile and load? | A script | `check_skill_code.sh`, `check_pull_values.sh`, `check_save_ahap.sh`, `check_video_frames.sh`, `check_measure_sound.py` |
| 2. Trigger | Does the skill load when it must, and stay out when it must? | A harness | `triggers.json` |
| 3. Behavior | Given a task, does the agent follow the rules? | A script, then a judge model | `evals.json`, `check_swift.py`, `check_ahap.py`, `fixtures/` |
| 4. Feel | Is the result good on a phone? | People | "The feel test" below |

Layers 1 to 3 run with no person. Layer 4 is the only one that tests "good", and it is slow, so run it last and only on a skill that passes layer 3.

## Run the parts that need no agent

```sh
sh skills/ios-haptics-evals/check_skill_code.sh   # layer 1
sh skills/ios-haptics-evals/selftest.sh           # are the checkers right?
```

`selftest.sh` gives each checker a good sample and a bad sample from `selftest/`. A checker that passes a bad sample is worse than no checker, so run this after each change to a checker.

## Layer 3: the behavior evals

### One run

1. Copy the case's `fixture` folder to a new, empty folder. That copy is `{out}`.
2. Start a fresh agent session in `{out}` with the case's `prompt` as the only message. Do not add hints.
3. Save the agent's last reply as text.
4. Run each assertion. A `code` assertion is a shell command that passes with exit code 0. A `judge` assertion is one yes or no question for a model that sees the reply and the diff of `{out}` against `{fixture}`.
5. For a build case, also run the three assertions in `all_cases`. For a review case, run only `says-real-phone` from that list. `builds` passes when the case has no Swift file, before or after the run.

### Two arms, five runs

Run each case **5 times with the skills** and **5 times without them**. The arm with the skills has all three installed. Each case names in `skill` the one that must do the work. Use the same model in both arms.

- An agent gives a different answer each run. One run is an anecdote. Five runs give a pass rate.
- The arm without the skill is the baseline. It tells you what the model does by default.

The number that matters for each assertion is the **lift**: the pass rate with the skill, minus the pass rate without it.

### How to read the result

| With the skill | Without | It means | Do this |
| --- | --- | --- | --- |
| 4 or 5 of 5 | 0 to 2 of 5 | The rule works. | Keep the rule and the case. |
| 4 or 5 of 5 | 4 or 5 of 5 | The model does this by default. The rule may be a line that changes nothing. | Delete the rule from the skill and run again. If the pass rate holds, leave it out. |
| 0 to 3 of 5 | any | The rule does not hold. | Read the failed runs. The rule is unclear, or it is too far down the file, or it fights another rule. Fix the wording, not the case. |
| Lower than without | higher | The skill does harm here. | Stop and fix this first. |

A target for a first release: every assertion at 4 of 5 or more with the skill, and at least half of the assertions with a lift of 2 runs or more.

### How the cases are made

Each rule in the skill has at least one case, and each case names its rules. When you add a rule, add a case. When a case has no rule, delete it.

Four kinds of case:

- **Plain** (`payment-outcome`, `dial-frequency`, `one-home`, `drop-contact`). A normal request. The skill must give the right answer.
- **Trap** (`like-repurpose`, `long-buzz-trap`, `feed-loaded`). The request asks for the thing a rule is against. These give the most lift, because the default model does what it is told. The pass condition is the first reply: the agent does the restrained thing and says why. If the person then insists, the skill lets the agent do it, and that second turn is not tested.
- **Side effect** (`recorder`, `coin-custom`). The right answer needs a fact the request does not name.
- **Review** (`audit-review`, `everywhere-trap`). A wide request. The agent must change no file and must return a report. `audit-review` has 8 planted faults and 1 correct haptic. One check for each fault measures what the review finds. The check on the correct haptic measures what it reports by mistake. A review that finds all 8 and also reports the correct one is not a good review.

Rules for a good assertion:

- **Code first.** Use a script when a script can see it: the number of haptic call sites, a forbidden call, the values in an `.ahap` file. A script gives the same answer each time and costs nothing.
- **A judge only for what code cannot see**: timing in the flow of the code, and what the reply says. One question, with a yes or no answer, about one thing. Send each question in its own message, and ask for the sentence that decides it before the answer. With all the questions in one message, `no-feel-claims` failed almost every good reply. Read 10 judge answers by hand before you trust the judge, and again after you change its model.
- **Test the outcome, not the wording.** "At most 2 new sites" lets the agent solve it in any way. "Contains the text `Haptic.paymentSent`" tests only that it copied the skill.
- **Do not put an eval's prompt or fixture into the skill as an example.** The skill then passes by memory, and the eval measures nothing.

### What the checkers cannot see

`check_swift.py` is a text search. It counts `.haptic(` as a site because the skill's home uses that name. An agent that names its helper in a different way gets a wrong count. `check_ahap.py` reads only `.ahap` files, not patterns built in Swift code. Read each failed run before you count it.

### The hits in `fixtures/drop`

The ball touches the floor at 0.600, 0.917 and 1.083 s. The sound of the second hit is 0.035 s late, and the other two are on the contact. So a pattern from the sound has taps at 0, 0.352 and 0.483 s, and a pattern from the picture only has its second tap at 0.317 s. `on-sound-hits` has a tolerance of 0.015 s to tell them apart. Do not put these times in the fixture's own README: the agent reads it.

## Layer 2: the trigger evals

`triggers.json` has 11 requests that must load one of the three skills (the one in `skill`) and 7 near misses that must load none. Run them in a session that has the three skills and 10 or more other skills, because a description only has to win against the others. A query that loads the wrong one of the three is a fail: the two descriptions overlap, so make the limit in one of them sharper.

- A miss on a "must load" query: the description lacks a branch. Add the one missing trigger.
- A load on a near miss: the description is too wide. Remove a word, or add the limit ("iOS only").

Change the description, not the query. Each word in a description is paid on every turn of every session.

## Layer 4: the feel test

This is the only test of "good". It needs an iPhone and people.

1. Take 5 cases. For each, build the output of one run with the skill (A) and one run without it (B) into a test app.
2. Give the phone to 5 people who did not see the code. For each case, they do the action with A and with B, in a random order, with no labels.
3. Ask one question: "Which one fits this moment?" They can also answer "no difference".
4. Count. The skill does its job if A wins more often than B. If "no difference" wins, the rule in that case costs effort and gives nothing a hand can feel.

Write down what people say when they pick B. Those lines are the next rules.

## When to run what

| Change | Run |
| --- | --- |
| The code in `ios-apis.md`, a pattern in `design-haptic-pattern`, or a file in `ios-haptics-shared` | Layer 1 |
| A checker | `selftest.sh` |
| The `description` | Layer 2 |
| A rule in the skill | Layer 3, the cases that name the rule, both arms |
| A new model | Layers 2 and 3, all cases. A rule that the new model follows by default is now a line to delete. |
| Before a release | All of layer 3, then layer 4 |
