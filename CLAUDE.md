# Hybrid Rounds

Shared rules for all the owner's Garmin apps are in `../CLAUDE.md`, which Claude Code loads on its own. This file adds
what is specific to this app, and wins where the two differ. `README.md` describes the field and how to test it.

**This repo is public.** Keep the owner's personal details (body measurements, heart rate, calories, workout files,
email) and business plans out of every file and commit message.

Hybrid Rounds is a Connect IQ data field (Monkey C) for Garmin's own HIIT activity, for classes that alternate runs and
strength. It works out run distance, which HIIT doesn't measure, and names the rounds.

## Status (2026-12-27)

A test build for the fēnix 8 47mm only. The first class was on 2026-12-27, with a build copied over USB.
What it showed, and what was changed the same day:

- **Rounds work**: Strength, Rest and Run follow the Lap presses. HIIT sends a round event of type 14
  (`SPLIT_TYPE_WORKOUT_ROUND`) when a round starts and none when Rest starts, so Rest comes from the
  lap fallback, 2 s late; its time counts from the Lap press. The first round event comes before
  `onTimerStart`, so whichever comes first starts the workout.
- **Distances were 10% and 14% short**, nothing learned yet. Cadence now comes from the last 10 seconds of
  steps, and the calibration was rebuilt (`docs/distance-model.md`).
- **The settings menu opens on the watch**, but the number screen stood still while changing a number.
  Numbers are now picked from Garmin's own lists (`docs/data-field-limits.md`).
- **The runs were in the file but not in Garmin Connect**: they weren't marked for the summary (fixed), and a
  build copied over USB never shows them. `./build.sh beta` makes the package for a store beta.
- **Round titles can't be changed**, and the activity's name comes from the HIIT copy's name on the watch
  (`docs/data-field-limits.md`).

The new versions have been tested in the simulator only: unit tests, and the lists by pressing the
buttons.

Next: the owner installs the beta (or the USB build) and takes it to a class. A beta starts with
nothing learned, as its saved data is its own; the USB build also uses the distances entered after the
first class. The class should answer (README § Testing on the watch):

- Do the lists work on the watch, also the last press, which closes two of them at once?
- With the beta: does Garmin Connect show the total and the runs?
- How far off is each run from the treadmill's, and does entering the distances bring the next class
  within a few percent? The file has the steps of every second (developer field 13), so a class can be
  worked out again with other settings.

Times: Strength's time is rounded to the nearest second, at most half a second off either way. An exact
match with Garmin's Elapsed Time isn't possible: the watch redraws the field about once a second, at any
point within the timer's second, and data fields can't use `Toybox.Timer` (SDK 9.3.1 docs).

## Build and test

`./build.sh` (debug), `release` (the one to copy to the watch), `beta` (the package for a store beta, with an
app id of its own; never change either id), `test`, `demo` (steps through the phases in the simulator with
made-up distances). After `demo`, set Data Fields > Layout > 5 Fields and Background Color > Black in
the simulator. The tests change the simulator's stored settings. After several runs the simulator stops answering:
restart it (shared rules).

## Code map

- `source/HybridRoundsView.mc`: round tracking, distance per second (`compute`, `measure`), FIT values,
  drawing, demo
- `source/SettingsMenu.mc`: the settings menu on the watch (`getSettingsView`), same properties as the
  phone's settings. Only `Menu2`: a screen of our own doesn't redraw there.
- `source/Stride.mc`: starting step length from the average treadmill speed setting and the user's own
  cadence, and the cadence from the step count (`StepCadence`)
- `source/Calibration.mc`: real step length per cadence band, learned from the Run 1-4 distances entered
  after class; `RunLog`, what the field keeps of a run
- `source/Tests.mc`: unit tests, only in test builds; `shortClass` plays a class second by second
- `resources/fit.xml`: saved values. Ids match `createField` in the view; never reuse one (9-12 are
  used up). 20 of the 32 bytes per message are used in the session, 2 in the records. Id 13, the steps,
  is for the test build.
- `resources-beta/`, `beta.jungle`: the store beta's name and build
- `docs/`: `research.md` (why a data field), `competitors-data-fields.md`, `hiit-fit-file.md` (what HIIT records),
  `cadence-and-steps.md`, `distance-model.md` (how distance and calibration work, and why),
  `data-field-limits.md` (settings screens, Garmin Connect, round and activity names)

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
  1-4 entries. So a "No runs" choice for "Start with" isn't needed for now. The field works in the
  copy (first class). The copy's name becomes the activity's name in Garmin Connect.

## Before a store release

Turn "Show test info" off by default, remove the hidden steps value (id 13), replace the placeholder icon,
add and check other watches (round events need API 5.2.2; some may report steps late or in bursts,
`docs/cadence-and-steps.md`), and write the store listing (`garmin-store-listing` skill).
