# Cadence and step count in a data field, 2026-12-21

Where Hybrid Rounds can get the user's cadence and steps during HIIT runs.

## Answer from the first class (fēnix 8, 2026-12-27)

The field measured it during the run rounds and saved it to the activity:

- **HIIT gives no live cadence**: `Activity.Info.currentCadence` had no value in any of the running
  seconds.
- **The step count updates almost every second**: it changed in 92% of them, standing still included.
  The slow updates reported below don't happen here, so a cadence from the last 10 seconds of steps
  works, and few steps, if any, can arrive late at a round change.
- `compute` runs once a second.

What the field does with it: [distance-model.md](distance-model.md).

## Before the class: forum reports, 2026-12-21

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
