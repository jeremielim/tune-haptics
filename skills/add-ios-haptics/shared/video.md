# Haptics from a video

How to look at a video or a screen recording, find the moments, and say which ones earn a haptic. You cannot play a video, but you can read its frames as pictures.

## 1. Look at the full video

Make the sheets in a temporary folder, not in the project. `video-frames.sh` is next to this file:

```sh
frames=$(mktemp -d)
bash video-frames.sh <video> "$frames"
```

Read every sheet. Pink lines divide the frames. Each frame is the full picture at one time, so the row below is the same place later, not a lower part of it. The script prints the time of each frame, row by row, in the order of the pictures. It needs `ffmpeg`. When that is missing, ask before you install it.

Write a list of **events**, each with a rough time: a thing lands, stops, snaps, breaks, changes state, or starts to move. Look at the things that do not move too, because a contact needs two things.

When the script made `sound.wav`, measure it now ("Read the dials from the media" in [`materials.md`](materials.md)). A short Python script with only the standard library (`wave`) can find the start, the level and the main frequency of each hit. Write a second list, of the **hits**, each with its time. Do not join the two lists yet: a hit is not proof that something on screen landed.

A video longer than 6 s gets wider steps, and a fast hit can fall between two of them. Use `STEP=0.1`, or ask which part matters.

## 2. Look closely at each event and each hit

Get each frame between the sheet frame **before** the first one that shows the event and the sheet frame **after** it. The true contact can be anywhere in that gap. When the ball is first on the floor at 0.60 s, and the steps are 0.1 s:

```sh
bash video-frames.sh <video> "$frames" 0.50 0.70
```

With steps of 0.5 s, the same event needs 0.5 s on each side.

Do the same for **each hit** in the sound, from 0.1 s before it to 0.1 s after it, when no close sheet has those frames yet. Compare the frames before the hit with the frames after it, and write what changed:

- A thing moved, met another thing, and stopped or turned: the hit belongs to that contact.
- Each thing is in the same place before and after, or only grows, shrinks or drifts: the hit has **no event**. A thing that was already at rest did not land again.

For a small thing, add `CROP=width:height:x:y` to look at one part of the picture.

The **contact** is the first frame where the two things touch, or where the new state shows. In a bounce, it is the lowest point, where the direction turns. Do not take the time from the first sheets: their steps are too wide.

**Done when** each event has a contact time from a close sheet, or a note that it has no contact, and each hit has the contact it belongs to, or "no event". Name only things that you can see in a close sheet.

## 3. Picture, sound and code

When they do not agree, use this order:

| Question | Who decides |
| --- | --- |
| Is there a haptic at all? | **The picture**, with the cause (step 4). A sound with no event on screen (music, a voice, a sound from the room) gets no haptic. |
| When does it play? | **The code**, when you have it and it states the time. Else **the sound**, when a hit in it is 0.05 s or less from the contact: a sound has a sharper start than a frame. Else **the picture**. |
| How hard is it (sharpness)? | **The sound** of that hit. With no sound, the shape and the material in the picture. |
| How strong is it (intensity)? | **The size** in the picture sets the range for the first hit. How loud each hit is next to the loudest picks the value. With no sound, the speed at the hit does. Later bounces may go below the range. |

- **A hit with no event gets no haptic**, also when it is the loudest one. Do not make up a contact to explain it. Give it a row in the list of step 4, with the verdict *none*.
- A sound that belongs to a contact and is more than 0.05 s from it is a fault in the app or in the recording. Keep the haptic on the contact, and tell the person how far off the sound is.
- The contact times win over the style: a stylized bounce keeps its uneven gaps.
- The words of the person win over all of these: "follow the music" makes the sound the source.
- Do not guess from the picture what a hit sounds like. Use the values that you measured in step 1.

## 4. Give each event a verdict

Use "Verdicts" in [`rules.md`](rules.md), with its two tests. Most events in a video get *none*: a thing that moves is not a reason for a haptic.

A video does not show the finger, so it does not show the cause. Before the verdicts, list the files in the project, and read the README and the code for the moment. Find the cause there or in the words of the person. Ask only when none of them says it. An event with no cause from the person gets *none*.

A bounce is one event with one haptic: a pattern with a tap for each contact that fits the limits in [`pattern-limits.md`](pattern-limits.md). Keep the first contact. Leave out a contact that is too late, too close to a stronger one, or one too many, and leave out the weakest first. Do not move a contact to make it fit. Say in the hand-off which ones you left out.

Show the list, with a row for each event and for each hit that has no event:

| Time | What happens | Cause | Verdict | Haptic | Why |
| --- | --- | --- | --- | --- | --- |

When the person asked what fits, stop there and ask which rows to do. When they asked for one named haptic, make it, and put the list in the hand-off.

## 5. From video time to app time

- **The pattern starts at 0 on the first tap**, not at the start of the video. Subtract the time of the first tap, the one you chose in step 3, from the time of every tap.
- **The app starts the pattern at the time of that same tap.** When the picture set it, that is the contact. When the sound set it, that is the start of the hit in the sound: start both in the same call. When the app can start the pattern only on the contact, and the first hit is 0.04 s after it, add 0.04 s to every tap. Say in the hand-off which start the pattern needs.
- **A video can lie about time.** It can be slow motion, sped up, or cut. When the motion looks too slow for its size, or the code has other durations, say so. The code wins.
- **Know the error.** The time is right to about one frame: 0.017 s at 60 frames each second, 0.033 s at 30. Under 30, tell the person that the times are rough.

In the hand-off, give the list from step 4, the name of the video, the contact times you read, what set the time of each tap (the code, the sound or the picture), and each sound that gets no haptic.
