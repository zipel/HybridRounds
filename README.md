# Hybrid Rounds

A Connect IQ data field for Garmin's own HIIT activity, for classes that mix runs and strength
(CrossFit, Hyrox, Barry's). It follows the rounds, measures each run's distance and shows the
number Garmin's fields don't have:

| Phase | Label line | Large value |
|---|---|---|
| Before start | START WITH | Run or Strength |
| Run | RUN 2 · pace | This run's distance |
| Rest | REST · NEXT | Strength 2 (or Run 3) |
| Strength | STRENGTH 2 · RUN TOTAL | All runs so far |

Rounds alternate strictly from the "Start with" setting (Run or Strength). It saves the total
run distance and Runs 1 to 8 to the activity (Garmin Connect's Connect IQ section).

Status, 2026-12-20: a test build for the fēnix 8 47mm only. The round logic passes its unit
tests in the simulator; nothing has been tried on a watch yet.

## Building

```bash
./build.sh            # debug build for fenix847mm
./build.sh release    # build to copy to the watch: bin/HybridRounds-fenix847mm-release.prg
./build.sh test       # unit tests; read the PASSED line, the exit status is 1 anyway
./build.sh demo       # simulator demo: steps through the phases with made-up distances
```

In the simulator, pick Data Fields > Layout > 5 Fields and Background Color > Black. The
simulator puts the field in every slot; Field 2 is the second row. Its settings are shared with
the unit tests, which leave "Start with" on Strength.

![Run](docs/images/sim-1-run.jpg) ![Rest](docs/images/sim-2-rest.jpg) ![Strength](docs/images/sim-3-strength.jpg)

## Testing on the watch

1. Copy `bin/HybridRounds-fenix847mm-release.prg` to the watch's `GARMIN/APPS` folder.
2. HIIT > settings > Data Screens: pick the 5-field layout and put Hybrid Rounds in Field 2
   (the large one).
3. A build copied to the watch over USB has no settings anywhere: the phone's Connect IQ app shows
   them only for store (or store beta) installs, and the field has no settings menu on the watch
   yet. It runs on the defaults in `resources/settings/properties.xml`: starts with Strength,
   10 km/h, test info on, and Runs 1-4 can't be entered.
4. "Show test info" adds `L<laps> S<round events> #<last round type> <step length in use>` to the
   label line. Note
   what it shows after each Lap press: that tells whether HIIT sends round events.

What to check:
- Does it change phase on each Lap press, and does Rest show?
- Run distance against the treadmill's.
- In Garmin Connect: the Connect IQ values, and whether unused Run 4 to 8 show as 0 or not at all.

## How it works

- Round changes come from `onTimerSplitStart` (API 5.2.2) and its split type, active or rest.
  If a Lap press brings no round event within 2 s, the lap itself alternates round and rest.
- Run distance: GPS distance when HIIT records it, otherwise steps × a running step length,
  whichever grew more during the run. The step length (`source/Stride.mc`) starts from the
  "Average treadmill speed" setting and the height in the Garmin profile: at the usual
  speed a 1.70 m runner takes about 168 steps a minute, so 12 km/h gives 1.19 m a step. Each 1%
  more cadence counts as about 2% longer steps (within 0.6-1.4 times), and under 130 steps a
  minute is walking (0.41 × height). General figures, not the user's: once the user's real step
  length is learned for a pace (below), that replaces them.

## Distance correction

After class, enter what the treadmill showed for Runs 1 to 4 in the field's settings (not possible
yet in a build copied over USB, see above). Leave a run at 0 if you don't know it. The field kept each run's step count and average
cadence, so each entry gives your real step length for that run: distance / steps. It is learned
per cadence band (under 150, 150s, 160s, 170s, 180+ steps per minute), as a step is longer the
faster you run.

- A band with a learned length uses it, whatever the usual speed setting says: changing that
  setting later doesn't undo what was learned.
- A band with nothing learned yet uses the starting estimate, scaled the way the nearest learned
  band differs from its estimate. With nothing learned at all, the starting estimate.
- Each band averages its last 5 entries. An entry is used once and then cleared. A step under
  0.4 m or over 2 m is taken as a typo and ignored. Runs measured by GPS are skipped.
- Enter them before the next class: starting a new one replaces the saved step counts.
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
