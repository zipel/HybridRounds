# Research, 2026-12-19 to 2026-12-20

Why Hybrid Rounds is a data field inside Garmin's HIIT activity, not an app of its own.
From the SDK 9.3.1 docs and Connect IQ forum reports; nothing here was tried on a watch.

## Why a data field

- HIIT's Round / Rest list in Garmin Connect is most likely made of FIT split messages. An app
  can't write splits or strength sets: FitContributor covers only session, lap and record.
  So an app recording its own HIIT activity couldn't show rounds.
- A data field inside Garmin's HIIT keeps Garmin's rounds, heart rate, zones and data screens,
  and is told when a round starts or ends (`onTimerSplitStart` / `onTimerSplitEnd`, API 5.2.2,
  read-only: fēnix 8 and 9, Venu 4, Venu X1, Forerunner 70/170/570/970 and others, not fēnix 7).
- HIIT seems to measure no distance (one Forerunner 965 forum report), so the field works out
  run distance itself.

## Data field limits

- No button or touch input, no accelerometer (`Toybox.Sensor` crashes it), can't turn GPS on.
- Gets `Activity.Info` each second, and lap, timer and round events.
- Saves up to 16 values to the activity, 32 bytes per FIT message type.
- 128 KB memory on the fēnix 8.
- Forum: only 2 Connect IQ fields per activity work on the fēnix 8 (4 advertised).
- Garmin Connect showed a data field's summary values for HIIT, but not its graph in the
  Android app (forum report).

## Competitors (Connect IQ store, 2026-12-19)

- Hyrox Race Tracker - Hybrid Race (by Pacy, free, 100 downloads): closest. Runs with GPS or
  indoors, a training mode asking what each LAP was, stations with reps and weight.
- Hyrox Tracker by RunLabs (free, 10,000), Hybrid Smash (77.50 DKK, 1,000), OTF Tracker (free,
  100, treadmill distance learned from what you type in after class), Barry's Class Tracker
  (free, 10), HIIT Tracker (free, 50,000, heart rate only), Everpace (phone app, CrossFit).
- All of them are apps recording their own activity, so none keep Garmin's own HIIT rounds.

## Owner's choices

- Generic (CrossFit, Hyrox, Barry's), inside HIIT, rounds named like Garmin's: "Rest".
- A "Start with" setting (Run or Strength), then strict alternation. Two strength blocks in a
  row count as one Strength round.
- One box in Garmin's 5-field layout (Field 2, the large one), Garmin's own fields in the rest:
  no redrawing what Garmin already shows.

## Can HIIT be copied on the fēnix 8? (2026-12-25)

- **Yes, from the phone** (owner, 2026-12-25): Garmin Connect app > the watch's activity list > HIIT > three dots >
  copy. Not from the watch: HIIT isn't in its Copy Activity list (2026-12-24), and holding Menu on an activity in
  the Start list offers no copy either.
- [Garmin forum thread](https://forums.garmin.com/outdoor-recreation/outdoor-recreation/f/fenix-8-series/448298/cannot-copy-duplicate-run-activity)
  (about November 2026): it is about Run, not HIIT. Garmin staff named a "Duplicate Activity" item under
  Start > highlight Run > hold Menu. The asker found only Pin, Delete and Reorder there, and copied Run with
  Activities > Edit > Add > Copy Activity instead.
- The same thread: in the Garmin Connect phone app, most activities have a copy option in their three-dot menu.
- Some activities can't be copied, such as [Meditation](https://forums.garmin.com/apps-software/mobile-apps-web/f/garmin-connect-web/420107/want-to-copy-meditation-activity).
  No report found about HIIT, nor why the watch leaves it out.

## Would an app be better after all? (2026-12-28)

The owner asked again. For an app: no HIIT copy and no data screens to set up; it could open the number screen by itself after
each run, which a data field can't; and it has the whole screen. Against: Garmin's round list with the rests is lost,
pop-ups and heart rate screens have to be built, and it's a much bigger project. It couldn't fill in Garmin's Distance or a
round's exercise either ([data-field-limits.md](data-field-limits.md)). Suggested to the owner: release the data field first, and
think of an app only if people struggle with the setup.
