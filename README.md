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
   - **As a store beta**, "Hybrid Rounds Beta", which only your own Garmin account sees. Garmin Connect
     then shows the saved runs, and the phone's Connect IQ app the settings. Steps:
     [docs/data-field-limits.md](docs/data-field-limits.md#its-saved-values-show-in-garmin-connect-only-from-the-store).
     It's the same field, but an app of its own: it doesn't replace a build copied over USB.
   - **Over USB**: copy `bin/HybridRounds-fenix847mm-release.prg` to the watch's `GARMIN/APPS` folder. The
     runs are then only in the activity file, not in Garmin Connect.
2. HIIT > settings > Data Screens: pick the 5-field layout and put Hybrid Rounds in Field 2
   (the large one).
3. Settings: on the watch, look in HIIT's settings for Connect IQ Fields > Hybrid Rounds. Start with, Treadmill
   avg speed, Run 1-4 on treadmill (see The treadmill's distances) and Show test info. Numbers are entered digit
   by digit: Up and Down, swipes or taps on the arrows change the blue digit, Start or a tap on the number goes on and saves at the end, Back goes back. In the
   phone's Connect IQ app you type them, with the decimal sign your phone uses: 1.50 or 1,50.
4. "Show test info" adds `L<laps> S<round events> #<last round type> <step length in use>` to the
   label line. It helps when a phase doesn't change on a Lap press or a distance looks wrong; otherwise
   turn it off.

Before a class, a few minutes at home show most of it:
- Treadmill avg speed in the settings: does the digit change at every press, and does the blue move on with
  Start? On the phone: is there an example with the decimal sign, and does 1.50 or 1,50 arrive as 1.50?
- With the beta: start HIIT, press Lap for Rest and again for Run 1, and jog on the spot for a minute. Press Lap
  for Rest. While it runs, hold the middle-left button > the activity's settings > Connect IQ Fields > Hybrid
  Rounds Beta, enter 1.23 km for Run 1 and go back. (Nothing opens by itself.) Stop and save. Once synced, Garmin
  Connect should list 1230 m as "Run 1 distance" and as "Total run distance", apart from Garmin's own Distance,
  which stays 0. Runs that didn't take place are hidden. (Worked on 2026-12-27.)
- Can the settings be opened after Stop, too? Press the lower-right button for the data screens, then hold the
  middle-left one. That would be the calmest moment to enter the distances.

In the class: each run's distance against the treadmill's.

## How it works

- Round changes come from `onTimerSplitStart` (API 5.2.2) and its split type, active or rest.
  HIIT sends none when a rest starts, so a Lap press in a round shows Rest at once. A Lap press in a rest waits
  up to 2 s for the event, then starts the next round itself.
- Run distance: GPS distance when HIIT records it, otherwise steps × a step length, whichever is
  more. The cadence comes from the steps of the last 10 seconds, as HIIT gives none; under 130 a minute
  is walking (0.41 × the height in the Garmin profile). Until the user's real step length is learned
  (below), the "Treadmill avg speed" setting stands for their average cadence in the workout, and
  each 1% more cadence counts as about 2% longer steps. Why: [docs/distance-model.md](docs/distance-model.md).
- "Treadmill avg speed" is a run's distance / its time, for example 1.2 km in 8 minutes = 9 km/h. If
  it is 10% too low, runs come out about 10% short until something is learned.

## The treadmill's distances

In the field's settings, enter what the treadmill showed for Runs 1 to 4: "1.30 km (watch 1.24)" shows both. Leave
out a run you don't know.

- **Before you save the activity**, in a Rest or at the end of the class: the distance replaces the watch's in
  the activity, so Garmin Connect shows what the treadmill showed, in the total too. The runs still to come
  are measured with it.
- **After you saved it**: the activity stays as it is. The distance only corrects the next classes.

Either way it can be corrected until the next workout starts. Then the field learns from it for good and clears
it. It kept each run's steps, so the treadmill's distance tells it how long the steps really were. It learns that
per cadence band (under 150, 150s, 160s, 170s, 180+ steps per minute), as a step is longer the faster you
run.

- A band with a learned length uses it, whatever the speed setting says: changing that
  setting later doesn't undo what was learned.
- A band with nothing learned yet uses the starting estimate, scaled the way the nearest learned
  band differs from its estimate.
- Each band averages its last 5 entries. A step under 0.4 m or over 2 m is taken as a typo and
  ignored. Runs measured by GPS are skipped.
- Enter them before the next class: its runs replace the ones kept from this class.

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
