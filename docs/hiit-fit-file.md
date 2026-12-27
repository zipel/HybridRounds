# What Garmin's HIIT activity records

Two real files: a class without Lap presses (2026-12-21) and one with them (2026-12-27).

## With Lap presses, 2026-12-27

A class of 4 rounds on a fēnix 8, with Hybrid Rounds in a data screen (a build copied over USB).

- **Rounds are `set` messages (225)**, not laps: one per round (type 1, active) and one per rest (type 0),
  with start and length but no name. Garmin Connect's "Round 1, Rest, Round 2" list most likely
  comes from these. There are no lap messages.
- **Four `split` messages (312)**, type 14 (`SPLIT_TYPE_WORKOUT_ROUND`): each covers a round and the rest
  after it. One `split_summary` (313) sums them up.
- **No distance and no cadence**, as before.
- **The activity's name** is in the `sport` message: the name of the activity on the watch.
- **Hybrid Rounds' values are in the session message** as developer fields: the total and the runs
  that took place. Runs that didn't have 65535, FIT's "no value", not 0. The app id beside them is all
  zeros, as it was a build copied over USB ([data-field-limits.md](data-field-limits.md)).

## Without Lap presses, 2026-12-21

From one real activity: a treadmill and floor class of about an hour on a fēnix 8 (product 4536),
HIIT (sport 62, sub-sport 0), exported from Garmin Connect
(Export Original) and read with SaunaLoop's `tools/fit_summary.py` plus a short script that
prints record fields over time. No Lap presses that class: the file has no lap messages.

- **No distance**: the session's distance is 0, and every record's distance is 0. Confirms the
  forum report: HIIT doesn't measure distance, even with treadmill runs.
- **No cadence in the usual fields**: records carry no `cadence` (field 4), and the session has no
  average or max cadence. `Activity.Info.currentCadence` is empty in HIIT too (first class,
  [cadence-and-steps.md](cadence-and-steps.md)).
- **No GPS positions.**
- **An undocumented record field, 135**, every second, 0-176. During what look like the treadmill
  runs it stays at 155-176 for minutes, then drops to 30-100 on the floor. It is at exactly 176 in
  226 of 1,841 records and never above, so it is capped: a real cadence would sometimes go higher.
  It isn't cadence (2026-12-27): in a walk at an even pace it swung between about 30 and 155 while the
  file's real cadence hardly changed. Garmin doesn't document it, and a data field can't read it (it
  isn't in `Activity.Info`). Field 136 is wrist heart rate (same as field 3), 143 looks like body battery.
- **Four `split` messages (312)**, which together add up to the whole class, even without Lap presses.
  (Called `split_summary` here until 2026-12-27; that one is 313.)

Run distance therefore has to come from the field itself: [distance-model.md](distance-model.md).
