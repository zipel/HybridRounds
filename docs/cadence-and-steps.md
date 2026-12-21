# Cadence and step count in a data field, 2026-12-21

Where Hybrid Rounds can get the user's cadence and steps during HIIT runs. From Connect IQ forum
reports found online; nothing here has been tried on a watch yet. See also
[hiit-fit-file.md](hiit-fit-file.md): a real HIIT activity recorded no cadence field.

## How the field works now

Each second, `compute` uses Garmin's live cadence (`Activity.Info.currentCadence`) if it has a
value, otherwise the run's average from the step counter (`ActivityMonitor.getInfo().steps`):
steps since the run started / minutes since it started. Distance is steps counted × step length
for that cadence.

## Findings

- **Live cadence in HIIT: unknown.** Nothing found about HIIT. One developer got no cadence in
  inline skating on a fēnix 6S Pro
  ([bug report](https://forums.garmin.com/developer/connect-iq/i/bug-reports/cadence-for-inline-skating),
  unresolved). In a running activity, a data field's `currentCadence` matched Garmin's own
  cadence field with under a second of lag
  ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/260857/get-current-step-count-during-activity-in-watch-app)).
- **Cadence units differ by watch**: some report steps per minute, others half that
  (revolutions): a fēnix 6 gave 90 where a Forerunner 735XT gave 180 in a run
  ([bug report](https://forums.garmin.com/developer/connect-iq/i/bug-reports/inconsistent-reporting-of-info-currentcadence-across-devices-steps-in-some-revolutions-with-half-the-value-in-others)).
  A value under about 110 while running is likely halved.
- **The step count can lag a lot on real watches.** For watch faces it updated about once a
  minute ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/439177/activitymonitor-info-steps-update-cadence-in-watch-faces),
  [forum](https://forums.garmin.com/developer/connect-iq/f/discussion/399666/get-step-count-from-activity-monitor-on-watch-face-to-update-faster-than-once-every-minute)).
  During an activity, one developer saw it update only while looking at the watch, another saw
  it stop while the screen wasn't viewed
  ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/260857/get-current-step-count-during-activity-in-watch-app)).
  In a thread about recording apps, an experienced developer called it normal for steps to update
  only a few times a minute, on watch faces too, and said some devices ignore bursts under about 10
  steps. The other developer's recording showed long gaps with no new steps, and the count moved
  when they looked at the watch
  ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/261480/activitymonitor-getinfo-idles),
  over 6 years old, at least partly a fēnix 6S Pro). Nothing found for HIIT or the fēnix 8.
  Garmin doesn't document how fresh `ActivityMonitor.Info` is. The simulator updates it quickly,
  so it can't show this.

## What it means

- A step-count window (cadence from the last ~15 s of steps) would jump or stall if steps
  arrive once a minute: not worth building before this is measured.
- Per-run distances from the step count could be off at round changes: steps taken at the end
  of a run may only be counted during the following Rest. As the code is now, those late steps
  are dropped, so the run and the total would both be short.
- If HIIT gives live cadence, distance could come from cadence × time × step length each second,
  without the step counter.

## Recommended next step

Before changing how distance is worked out, let the field measure both on the watch and save
the results to the activity (Garmin Connect's Connect IQ section), with nothing on screen:
how many running seconds had a live cadence, its average, and how often the step count changed.
One class then answers both questions.

## The check in the field (added 2026-12-21)

During run rounds the field saves four session values, listed in Garmin Connect's Connect IQ
section after class (nothing on screen):

- **Test: run secs**: seconds of running measured.
- **Test: live cadence secs**: of those, seconds where `currentCadence` had a value above 0.
  0 means HIIT gives no live cadence; close to run secs means it does.
- **Test: avg live cadence**: its average in steps per minute. About 80-90 instead of 160-180
  would mean halved values.
- **Test: step update secs**: seconds in which the step count went up. Close to run secs means
  it updates every second or two; about run secs / 60 means once a minute.
