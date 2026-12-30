# Hybrid Rounds

Shared rules for all the owner's Garmin apps are in `../CLAUDE.md`, which Claude Code loads on its own. This file adds
what is specific to this app, and wins where the two differ. `README.md` describes the field and how to test it.

**This repo is public.** Keep the owner's personal details (body measurements, heart rate, calories, workout files,
email) and business plans out of every file and commit message. Run distances are fine as examples (owner, 2026-12-27).

Hybrid Rounds is a Connect IQ data field (Monkey C) for Garmin's own HIIT activity, for classes that alternate runs and
strength. It works out run distance, which HIIT doesn't measure, and names the rounds.

## Status (2026-12-30)

**1.1.0, uploaded by the owner on 2026-12-30**, adds 40 watches before API 5.2.2 (owner's request, 2026-12-30), all with API 5.0 or later: Venu 2 and 3,
Forerunner 165 to 965, fēnix 7, epix and others. They have no round events, so every Lap press moves on at once (`roundEvents` in the view).
Not tried on a real one. The list, and which can't: `docs/older-watches.md`.

Version 1.0.0, for the 33 watches with API 5.2.2 and enough memory (owner chose all newer watches), was uploaded to the store by the owner on
2026-12-28 and approved by 2026-12-29: texts, form answers and images are in `store/listing.md`. Only the owner's fēnix 8 47mm has been tried in a class. The first class was on 2026-12-27, with a build copied over USB.
What it showed, and what was changed the same day:

- **Rounds work**: Strength, Rest and Run follow the Lap presses. HIIT sends a round event of type 14
  (`SPLIT_TYPE_WORKOUT_ROUND`) when a round starts and none when Rest starts, so Rest comes from the
  Lap press itself (at once since 0.9.2; 2 s late before, too slow for the owner). The first round event comes before
  `onTimerStart`, so whichever comes first starts the workout.
- **Distances were 10% and 14% short**, nothing learned yet. Cadence now comes from the last 10 seconds of
  steps, and the calibration was rebuilt (`docs/distance-model.md`).
- **The settings menu opens on the watch**, but the number screen stood still while changing a number. It
  now closes and opens again at every press, which draws it anew (`docs/data-field-limits.md`).
- **The runs were in the file but not in Garmin Connect**: they weren't marked for the summary (fixed), and a
  build copied over USB never shows them.
- **The owner wants the treadmill's distances in Garmin Connect.** Nothing an app saved can be changed later, but
  distances entered before the activity is saved now replace the measured ones in it (`readEntries`).
- **Round titles can't be changed by the field**; on Garmin Connect's website each round has "Choose an Exercise",
  with "Treadmill" in the list. The activity's name comes from the HIIT copy's name on the watch
  (`docs/data-field-limits.md`).

**It works at home, installed from the store** (owner's fēnix 8, 2026-12-27, two short tries with a private store beta, since
dropped): distances entered in the rest after the runs came out exactly in the file and in Garmin Connect, and the runs
that didn't take place are hidden. The measuring wasn't tested (hardly any steps).

**Next (owner, 2026-12-28): straight to the public data field, no more betas.** The test info setting is gone. The
listing, a new cover and a new icon were made the same day (the owner found the beta's cover horrible). Open questions:

- With 0.9.2 (a beta, since deleted) the arrows could be tapped on the owner's watch, and Rest showed
  fast enough (owner, 2026-12-28). Do the settings open after Stop, too? Distances typed on the phone arrive (owner, 2026-12-28).
- Before the next class, 1.0.0 has to go on the watch from the store, into the HIIT copy, with its settings entered again:
  the owner deleted the beta and hadn't installed 1.0.0 yet (2026-12-29).
- The owner keeps the speed setting at 10 km/h, their usual average; the first class (about 8.5, or 9.2 without the
  seconds with no new steps) was a weak day. On such a day Run 1 comes out too long until its distance is entered.
- Garmin Connect's website shows the pace text and hides it for runs that didn't take place (2026-12-29, seen with the first
  class's edited file, imported under the store app's id). Not yet seen with a class recorded by 1.0.0 itself.
- In the class: how far off is each run from the treadmill's? One class is enough to judge the calibration: the file
  has the steps in every record (developer field 13), so it can be learned from one run and checked on the others.

Times: Strength's time is rounded to the nearest second, at most half a second off either way. An exact
match with Garmin's Elapsed Time isn't possible: the watch redraws the field about once a second, at any
point within the timer's second, and data fields can't use `Toybox.Timer` (SDK 9.3.1 docs).

**Known mistake, in 1.0.0 and 1.1.0** (2026-12-30): the speed preset 10 counts as 10 mph (16 km/h) on a watch set to miles, so runs
come out about 60% too long until the speed is changed or distances are entered. The owner chose to
leave it as is (2026-12-30): don't offer a fix again unless users report it. Miles have no tests.

## Build and test

`./build.sh` (debug), `release` (the one to copy to the watch), `export` (the store package), `test`, `demo` (steps through the phases in the simulator with
made-up distances). After `demo`, set Data Fields > Layout > 5 Fields and Background Color > Black in
the simulator. The tests change the simulator's stored settings. After several runs the simulator stops answering:
restart it (shared rules).

## Code map

- `source/HybridRoundsView.mc`: round tracking, distance per second (`compute`, `measure`), FIT values,
  drawing, demo
- `source/SettingsMenu.mc`: the settings menu on the watch (`getSettingsView`), same properties as the
  phone's settings; the number screen, which reopens itself at every press; reading the numbers
- `source/Stride.mc`: starting step length from the average treadmill speed setting and the user's own
  cadence, and the cadence from the step count (`StepCadence`)
- `source/Calibration.mc`: real step length per cadence band, learned from the Run 1-4 distances entered
  after class; `RunLog`, what the field keeps of a run
- `source/Tests.mc`: unit tests, only in test builds; `shortClass` plays a class second by second
- `resources/fit.xml`: saved values. Ids match `createField` in the view; never reuse one (9-12 are
  used up, 0 and 5-8 too). 30 of the 32 bytes per message are used in the session, 2 in the records. Id 13, the
  steps, is for checking the distances.
- `tools/fit/`: Python scripts for activity files: `fitdump.py` (read), `replay.py` (work a class out again from its steps),
  `set_distance.py` (fill in Garmin's Distance and name the rounds; Garmin Connect refuses the names, so clear them before
  importing; its result has to replace the original by hand),
  `to_store_app.py` (that file with the store entry's app id and the pace)
- `store/`: the store listing, its images and the privacy notice (published at zipel.github.io/hybridrounds/privacy: change
  both together). `icon.svg` is also copied to `resources/drawables/launcher_icon.svg`
- `tools/store-screenshots/`: `run.sh` and `ShotView.mc` show the screens to capture, `hero.sh` renders hero and cover
- `docs/`: `older-watches.md` (watches without round events), `research.md` (why a data field), `competitors-data-fields.md`, `hiit-fit-file.md` (what HIIT records),
  `cadence-and-steps.md`, `distance-model.md` (how distance and calibration work, and why), `multisport.md` (Garmin's
  own way to record such a class, declined),
  `data-field-limits.md` (settings screens, Garmin Connect, round and activity names)

## Decisions (owner)

- A data field inside Garmin's HIIT, not an app: it keeps Garmin's Round/Rest list, zones and data screens.
- One activity per class, so not Garmin's Multisport, which records every round as a part of its own (owner, 2026-12-27).
- One box, Field 2 (the large one) of the 5-field layout. Don't redraw what Garmin's own fields already show.
- Rounds alternate strictly from "Start with" (default Strength). Two strength blocks in a row are one Strength round.
  Garmin's word is "Rest", not "break".
- Treadmills are shared and reset every round, so calibration is per run, for Runs 1-4 (8 rounds with strength).
- Calibration learns step lengths, not factors, so changing the speed setting doesn't undo what was learned.
- Height comes from the Garmin profile (`UserProfile` permission, approved).
- The icon is the "H" that looks like a dumbbell, not a runner (owner, 2026-12-28).
- The name stays "Hybrid Rounds". Don't put "Hyrox" in it (trademark).
- Strength and Rest show their own time, 0:00, as the large number (owner, 2026-12-25); Rest names what's next above it.
  Run shows only its distance: the treadmill shows time and speed (pace removed, owner,
  2026-12-25). The run total is only saved to the activity.
- Phase times stay rounded to the nearest second, up to half a second early or late (owner, 2026-12-26), rather than
  never early but up to a second late. The owner compares them with Garmin's Elapsed Time in the bottom left field.
- Numbers are entered digit by digit on the watch, not picked from lists, and typed on the phone as 1.50. No example in
  the phone's titles: the preset 0.0 is enough (owner, 2026-12-28). Don't offer metres (1500) there (owner, 2026-12-27).
- Distance and pace are saved for Runs 1-4; the owner's classes have no more (owner, 2026-12-28). The watch's screen shows no pace.
- The speed setting is called "Treadmill avg speed" (owner, 2026-12-27).
- The treadmill's distances, entered before saving, go into the activity (owner, 2026-12-27).
- Public release without more betas (owner, 2026-12-28; before that, not until a class gave a solid result). Say beforehand what can't work yet or
  isn't checked: the owner lost a class to the missing distances in Garmin Connect.
- HIIT workouts without running: keep a copy of HIIT for classes, with the field only in the copy. The watch can't copy
  HIIT, but the Garmin Connect phone app can: the watch's activity list > HIIT > three dots > copy (owner, fēnix 8,
  2026-12-25). In a plain HIIT with the field, rounds would count as runs and replace the step counts kept for the Run
  1-4 entries. So a "No runs" choice for "Start with" isn't needed for now. The field works in the
  copy (first class). The copy's name becomes the activity's name in Garmin Connect.

## The store release

The hidden steps value (id 13) stays, to check and improve the distances (owner, 2026-12-28). What's left is in the checklist at the
end of `store/listing.md`. The other watches' layouts were seen in the simulator only; some may report steps late or in bursts
(`docs/cadence-and-steps.md`). The release is a new entry with
the id in `manifest.xml`, apart from the beta. The owner deleted the beta (2026-12-28), so the distances
recorded with it have probably vanished from Garmin Connect (`docs/data-field-limits.md`).
