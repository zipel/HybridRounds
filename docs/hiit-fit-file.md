# What Garmin's HIIT activity records, 2026-12-21

From one real activity: a treadmill and floor class of about an hour on a fēnix 8 (product 4536),
HIIT (sport 62, sub-sport 0), exported from Garmin Connect
(Export Original) and read with SaunaLoop's `tools/fit_summary.py` plus a short script that
prints record fields over time. No Lap presses that class: the file has no lap or split messages.

## Findings

- **No distance**: the session's distance is 0, and every record's distance is 0. Confirms the
  forum report: HIIT doesn't measure distance, even with treadmill runs.
- **No cadence in the usual fields**: records carry no `cadence` (field 4), and the session has no
  average or max cadence. So `Activity.Info.currentCadence` is most likely empty in HIIT; Hybrid
  Rounds falls back to each run's average cadence from the step count. To confirm on the watch.
- **No GPS positions.**
- **An undocumented record field, 135**, every second, 0-176. During what look like the treadmill
  runs it stays at 155-176 for minutes, then drops to 30-100 on the floor. It is at exactly 176 in
  226 of 1,841 records and never above, so it is capped: a real cadence would sometimes go higher.
  Six long blocks at 140 or more (start-end in seconds from the start): 1030-1229, 1344-1473,
  1650-1736, 1816-1882, 2731-2837, 2860-2924. It could be a capped cadence or some intensity
  measure. Garmin doesn't document it, and a data field can't read it (it isn't in
  `Activity.Info`). Field 136 is wrist heart rate (same as field 3), 143 looks like body battery.
- **Four `split_summary` messages (312)**, which together add up to the whole class: their times
  sum to the elapsed time and their calories to the session's. So HIIT keeps
  totals for kinds of splits even without Lap presses. Their meaning isn't documented.

## What it means for Hybrid Rounds

- Run distance has to come from the field itself: steps × step length (`source/Stride.mc`).
- Cadence comes from the step counter, as an average per run, unless the watch fills
  `currentCadence` after all. The "Show test info" line should show which (to add).
- A class with Lap presses would show whether HIIT writes split messages for rounds.
