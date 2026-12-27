# How run distance is worked out, 2026-12-27

HIIT measures no distance ([hiit-fit-file.md](hiit-fit-file.md)), so the field counts steps and
multiplies them by a step length. This is why it does so the way it does since the first class.

## What the first class showed

Two treadmill runs, nothing learned yet, the speed setting at its default of 10 km/h: the field came out
10% and 14% short.

- HIIT gave no live cadence in any second, and the step count changed in 92% of the running
  seconds ([cadence-and-steps.md](cadence-and-steps.md)).
- Without live cadence the field used the run's average so far: steps since the run began / minutes.
  After standing still at the start, that average stays low for minutes, so running steps got the
  length of slow running or even walking.
- Entering the treadmill's distances would have changed little. They were learned for the cadence
  band of the run's average, and steps taken for walking are never corrected. Worked out again on
  eight made-up runs that fit the class's numbers, the same runs would still have come out up to 17%
  short in the next class.

## The model

- **Cadence**: the steps of the last 10 seconds. Under 130 a minute counts as walking, 0.41 x height
  a step.
- **Nothing learned yet**: the "Treadmill avg speed" setting belongs to the user's own average
  cadence in this workout. Each 1% more cadence makes a step about 2% longer. So a run comes out
  near that speed x the time spent running, and a setting that is 10% off makes it 10% off.
- **Learned**: one step length per cadence band (under 150, 150s, 160s, 170s, 180 and over). A run's
  entry stretches the lengths of its bands by the same share, until its running steps add up to the
  treadmill's distance without the walking. Each band averages its last 5 entries.
- Steps count only during a run round and while the activity timer runs.

## Why cadence bands

Compared on 120 made-up runners over six classes of 2 to 4 runs, with steady runs, intervals and
hills with walking, efforts from 12% slower to 14% faster than usual, and the treadmill's distances
entered after each class. Average error of a run's distance in classes 4 to 6, by how much the
runner's steps get longer with each 1% more cadence (nobody's own figure is known):

| Longer steps per 1% more cadence | Cadence bands | One average step length | One length, 2% rise |
|---|---|---|---|
| 0% | 2.9% | 1.0% | 12.2% |
| 1% | 1.7% | 3.2% | 3.2% |
| 2% | 1.6% | 4.3% | 1.6% |
| 4% | 2.6% | 5.1% | 3.0% |
| 6% | 3.6% | 5.5% | 4.0% |

Bands are the only one that stays good for every runner. In the second class, after one round of
entries, they were 1.7-5.9% off. A real treadmill and a real wrist add their own errors to all of
these.

The user's own cadence matters most before anything is learned: with the speed setting exactly right, a
first class was 5% off with it and 18% off with only the typical cadence for the height. The typical
one still counts for half a minute, so that a run doesn't start from nothing.

## What it can't see

- The belt running on while the user stands on the side rails: the treadmill counts it, steps don't.
- Steps the wrist doesn't feel, such as with a hand on the rail.

Both are in the treadmill's distances, so calibration takes in their usual amount.

## Checking a class

The activity file has the steps since the workout began in every record (developer field 13, "steps",
hidden in Garmin Connect). With them and the treadmill's distances, a class can be worked out again
with other settings, without another class. The watch doesn't save a record every second: with Smart recording they
were mostly 1 to 3 seconds apart in the first class, 12 at most. That changes a run by 0.2% on average and by
less than 1% at most (300 made-up runs).
