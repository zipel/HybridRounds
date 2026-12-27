# Hybrid Rounds

Shared rules for all the owner's Garmin apps are in `../CLAUDE.md`, which Claude Code loads on its own. This file adds
what is specific to this app, and wins where the two differ. `README.md` describes the field and how to test it.

**This repo is public.** Keep the owner's personal details (body measurements, heart rate, calories, workout files,
email) and business plans out of every file and commit message.

Hybrid Rounds is a Connect IQ data field (Monkey C) for Garmin's own HIIT activity, for classes that alternate runs and
strength. It works out run distance, which HIIT doesn't measure, and names the rounds.

## Status (2026-12-27)

A test build for the fēnix 8 47mm only. Unit tests pass in the simulator. On a real fēnix 8 (short
try, 2026-12-24) the phases follow the Lap presses: Strength 1, Rest, Run 1. HIIT sends a round event of type 14
(`SPLIT_TYPE_WORKOUT_ROUND`) when a round starts and none when Rest starts, so Rest comes from the lap fallback, 2 s
late; its time counts from the Lap press. The
first round event comes before `onTimerStart`, so whichever comes first starts the workout (until 2026-12-26 the
event skipped learning from Run 1-4 and reading the settings again).

Strength's time could run up to a second behind Garmin's Elapsed Time. Three screenshots (owner, 2026-12-26) showed the
timer isn't late: the field is redrawn about once a second, at any point within the timer's second. So the time is
rounded to the nearest second, at most half a second off either way. On the watch it now runs slightly ahead (owner,
2026-12-26). An exact match isn't possible: data fields can't use `Toybox.Timer` (SDK 9.3.1 docs), so the field can't
redraw itself when the second changes. The SDK gives data
fields no "move time". Distance and the settings menu haven't been checked on a watch either.

Next: the owner tries the build of 2026-12-26 (commit "Start the workout from the first round event; round phase times")
in a class, then sends the treadmill's distance per run, the run distances saved by the field and the four "Test: ..."
values. Nothing else is open. The class should answer (README § Testing on the watch):

- Does HIIT give live cadence, and how often does the step count update? The four "Test: ..." values saved to the
  activity answer both (`docs/cadence-and-steps.md`).
- Does the settings menu show on the watch (HIIT settings > Connect IQ Fields), and does it work there?
- How far off is each run's distance from the treadmill's?
- Do unused Runs 4 to 8 show as 0 in Garmin Connect, or not at all?
- Do entered Run 1-4 values clear on the watch when the next workout starts? That also confirms the start-of-workout
  fix, which has only been tested in the simulator. The order of the two events was worked out from a screenshot (the
  code in `onTimerStart` had never run although round 1 was on), not seen directly.

## Known problems, found by reading the code

- **Late steps are lost.** Steps count only while a run is being measured. If the watch updates its step count late,
  steps that arrive during the Rest are dropped, so the run and the total both come out short. Forum reports
  make late updates likely (a few times a minute), but none is about HIIT or the fēnix 8
  (`docs/cadence-and-steps.md`).
- **Halved cadence isn't handled.** Some watches report cadence as half the steps per minute. Under 130 counts as
  walking (`Stride.WALK_CADENCE`), so a run would be measured with short walking steps.
- **A pause isn't excluded**: `compute` also runs while the timer is stopped, and steps taken then count.

Wait for the results of the first class before changing how distance is worked out.

## Build and test

`./build.sh` (debug), `release` (the one to copy to the watch), `test`, `demo` (steps through the phases in the
simulator with made-up distances). After `demo`, set Data Fields > Layout > 5 Fields and Background Color > Black in
the simulator. The tests change the simulator's stored settings. After several runs the simulator stops answering:
restart it (shared rules).

## Code map

- `source/HybridRoundsView.mc`: round tracking, distance per second (`compute`), FIT values, drawing, demo
- `source/SettingsMenu.mc`: the settings menu on the watch (`getSettingsView`), same properties as the phone's settings
- `source/Stride.mc`: starting step length from profile height, the average treadmill speed setting and cadence
- `source/Calibration.mc`: real step length per cadence band, learned from the Run 1-4 distances entered after class
- `source/Tests.mc`: unit tests, only in test builds
- `resources/fit.xml`: saved values. Ids match `createField` in the view; never reuse one. 28 of the 32 bytes a data
  field gets per message are used. The four test values (ids 9-12) are for the test build.
- `docs/`: `research.md` (why a data field), `competitors-data-fields.md`, `hiit-fit-file.md` (what HIIT records),
  `cadence-and-steps.md`

## Decisions (owner)

- A data field inside Garmin's HIIT, not an app: it keeps Garmin's Round/Rest list, zones and data screens.
- One box, Field 2 (the large one) of the 5-field layout. Don't redraw what Garmin's own fields already show.
- Rounds alternate strictly from "Start with" (default Strength). Two strength blocks in a row are one Strength round.
  Garmin's word is "Rest", not "break".
- Treadmills are shared and reset every round, so calibration is per run, for Runs 1-4 (8 rounds with strength).
- Calibration learns step lengths, not factors, so changing the speed setting doesn't undo what was learned.
- Height comes from the Garmin profile (`UserProfile` permission, approved).
- The name stays "Hybrid Rounds". Don't put "Hyrox" in it (trademark).
- Strength and Rest show their own time, 0:00, as the large number (owner, 2026-12-25); Rest names what's next above it.
  Run shows only its distance: the treadmill shows time and speed (pace removed, owner,
  2026-12-25). The run total is only saved to the activity.
- Phase times stay rounded to the nearest second, up to half a second early or late (owner, 2026-12-26), rather than
  never early but up to a second late. The owner compares them with Garmin's Elapsed Time in the bottom left field.
- Declined for now: showing cadence in the test info line.
- HIIT workouts without running: keep a copy of HIIT for classes, with the field only in the copy. The watch can't copy
  HIIT, but the Garmin Connect phone app can: the watch's activity list > HIIT > three dots > copy (owner, fēnix 8,
  2026-12-25). In a plain HIIT with the field, rounds would count as runs and replace the step counts kept for the Run
  1-4 entries. So a "No runs" choice for "Start with" isn't needed for now. Not checked yet: that the field
  works in the copy.

## Before a store release

Turn "Show test info" off by default, remove the test values, replace the placeholder icon, add and check other
watches (round events need API 5.2.2), and write the store listing (`garmin-store-listing` skill).
