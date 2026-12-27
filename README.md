# Hybrid Rounds

A Connect IQ data field for Garmin's own HIIT activity, for classes that mix runs and strength
(CrossFit, Hyrox, Barry's). It follows the rounds, measures each run's distance and shows the
number Garmin's fields don't have:

| Phase | Label line | Large value |
|---|---|---|
| Before start | START WITH | Run or Strength |
| Run | RUN 2 | This run's distance |
| Rest | REST · NEXT: STRENGTH 2 | This rest's time, 0:00 |
| Strength | STRENGTH 2 | This round's time, 0:00 |

Rounds alternate strictly from the "Start with" setting (Run or Strength). It saves the total
run distance and Runs 1 to 8 to the activity. Garmin Connect shows them in the activity's Connect IQ
section when the field was installed from the Connect IQ store.

Status, 2026-12-27: a test build for the fēnix 8 47mm only. In its first class the phases
followed the Lap presses and the runs were saved. The times stay within about half a second of
Garmin's Elapsed Time: the watch decides when a data field is redrawn, so an exact match isn't possible.
Distance, calibration and number entry were reworked after that class; the new versions have been tested
in the simulator only, with whole classes played there (below).

## Building

```bash
./build.sh            # debug build for fenix847mm
./build.sh release    # build to copy to the watch: bin/HybridRounds-fenix847mm-release.prg
./build.sh beta       # package for a store beta: bin/HybridRounds-beta.iq
./build.sh test       # unit tests; read the PASSED line, the exit status is 1 anyway
./build.sh demo       # simulator demo: steps through the phases with made-up distances
```

To play a class in the simulator: `./build.sh run`, then Simulation > Activity Data. Start starts the activity,
Start Split with the type WORKOUT_ROUND is HIIT's round event, Lap begins a Rest. Stop and Save write a real
activity file to `$TMPDIR/com.garmin.connectiq/GARMIN/Activities`, with the field's values in it. Steps stand
still there, so a run's distance comes from the simulated speed.

In the simulator, pick Data Fields > Layout > 5 Fields and Background Color > Black. The
simulator puts the field in every slot; Field 2 is the second row. Settings > Trigger App Settings
opens the settings menu; use the 1 Field layout, as the menu is cut off in the last slot otherwise. Its
settings are shared with the unit tests, which leave "Start with" on Strength.

![Run](docs/images/sim-1-run.jpg) ![Rest](docs/images/sim-2-rest.jpg) ![Strength](docs/images/sim-3-strength.jpg)

## Testing on the watch

1. Install it, one of two ways:
   - **As a store beta**, which only your own Garmin account sees. Garmin Connect then shows the
     saved runs, and the phone's Connect IQ app the settings. Steps:
     [docs/data-field-limits.md](docs/data-field-limits.md#its-saved-values-show-in-garmin-connect-only-from-the-store).
   - **Over USB**: copy `bin/HybridRounds-fenix847mm-release.prg` to the watch's `GARMIN/APPS` folder. The
     runs are then only in the activity file, not in Garmin Connect.
2. HIIT > settings > Data Screens: pick the 5-field layout and put Hybrid Rounds in Field 2
   (the large one).
3. Settings: on the watch, look in HIIT's settings for Connect IQ Fields > Hybrid Rounds. Start with, Treadmill
   speed, Last class: Run 1-4 (see Distance correction) and Show test info. Numbers are entered digit by
   digit: Up and Down change the blue digit, Start goes on and saves at the end, Back goes back. A run's
   line shows what the watch measured, and next to it what you entered. In the phone's Connect IQ app you
   type the numbers; if it doesn't take decimals, 1500 means 1.50 km and 85 means 8.5 km/h.
4. "Show test info" adds `L<laps> S<round events> #<last round type> <step length in use>` to the
   label line. It helps when a phase doesn't change on a Lap press or a distance looks wrong; otherwise
   turn it off.

Before a class, a few minutes at home show most of it:
- Treadmill speed in the settings: does the digit change at every press, and does the blue move on with Start?
- With the beta: start HIIT, press Lap for Rest and again for Run 1, jog on the spot for a minute, stop and
  save. Once synced, Garmin Connect should list "Total run distance" and "Run 1 distance". Does it hide Runs 2
  to 8, or show them empty?

In the class: each run's distance against the treadmill's, before and after entering them.

## How it works

- Round changes come from `onTimerSplitStart` (API 5.2.2) and its split type, active or rest.
  If a Lap press brings no round event within 2 s, the lap itself alternates round and rest.
- Run distance: GPS distance when HIIT records it, otherwise steps × a step length, whichever is
  more. The cadence comes from the steps of the last 10 seconds, as HIIT gives none; under 130 a minute
  is walking (0.41 × the height in the Garmin profile). Until the user's real step length is learned
  (below), the "Average treadmill speed" setting stands for their average cadence in the workout, and
  each 1% more cadence counts as about 2% longer steps. Why: [docs/distance-model.md](docs/distance-model.md).
- "Average treadmill speed" is a run's distance / its time, for example 1.2 km in 8 minutes = 9 km/h. If
  it is 10% too low, runs come out about 10% short until something is learned.

## Distance correction

After class, enter what the treadmill showed for Runs 1 to 4 in the field's settings. Leave out a run you
don't know. Until the next workout starts, an entry can be seen there and corrected; the start of
that workout uses it and clears it. The field kept each run's steps, so an entry tells it how long
the steps really were. It learns that per cadence band (under 150, 150s, 160s, 170s, 180+ steps per
minute), as a step is longer the faster you run.

- A band with a learned length uses it, whatever the speed setting says: changing that
  setting later doesn't undo what was learned.
- A band with nothing learned yet uses the starting estimate, scaled the way the nearest learned
  band differs from its estimate.
- Each band averages its last 5 entries. A step under 0.4 m or over 2 m is taken as a typo and
  ignored. Runs measured by GPS are skipped.
- Enter them before the next class: its runs replace the ones kept from this class.
- Values already saved in Garmin Connect stay as they were; what is learned applies to later
  classes.

## Removing a sideloaded build (forum reports, 2026-12-21)

On newer watches the `.prg` vanishes from `GARMIN/APPS` once installed, so it can't be deleted by hand,
and the Connect IQ phone app can't delete sideloads (a regression Garmin acknowledged). Ways that work:

- Garmin Express on the Mac: the watch > Manage Apps > delete it.
- The Connect IQ store on the watch, if it lists it.
- Take the field off every data screen first, or the removal may not go through.
- Its saved data (calibration) sits in `GARMIN/APPS/DATA` and `GARMIN/APPS/SETTINGS` under the same base name,
  possibly cut to 8 characters.

Sources: [forum](https://forums.garmin.com/apps-software/mobile-apps-web/f/connect-iq-store-android/367795/bug-regression-can-t-delete-side-loaded-apps-from-connect-iq/1772589),
[forum](https://forums.garmin.com/developer/connect-iq/f/discussion/414590/how-to-delete-watch-face-with-all-data).
