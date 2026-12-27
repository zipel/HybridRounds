# What a data field can't do, found in the first class, 2026-12-27

Four questions from the first class on a fēnix 8, with what is behind each and what Hybrid Rounds does.

## Its settings screens don't redraw themselves

The number screen for the treadmill speed and the run distances stood still on the watch: the digits
and the arrows didn't move, though the values were saved. In a data field's settings on a real watch,
`WatchUi.requestUpdate()` is ignored; only going to another screen draws anew
([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/303652/access-course-data-from-data-field),
[forum](https://forums.garmin.com/developer/connect-iq/f/discussion/424130/show-field-app-settings)).
The simulator does redraw, so it hides this.

Garmin's own menus (`Menu2`) are drawn by the watch and did work there: opening them, going back, and lines
the app changes. So numbers are now picked from `Menu2` lists: 1.5 km, then 1.50 km. The list with 100
lines takes about 18 KB of a data field's 128 KB (simulator).

## Its saved values show in Garmin Connect only from the store

The run distances were in the activity file, but nowhere in Garmin Connect. Two things are needed:

- `displayInActivitySummary="true"` on each value in `resources/fit.xml` (SDK docs, Activity
  Recording). It was missing until 2026-12-27. `bin/*-fit_contributions.json` shows the result as
  `activity-visible`.
- An install from the Connect IQ store. Garmin Connect takes the values' names from the store's copy of
  the app, so it shows none for a build copied over USB
  ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/231088/fitcontributor-data-not-appearing-in-garmin-connect---can-t-figure-out-how-to-debug)).
  In the file, such a build's app id is all zeros. An activity recorded that way can't be fixed later.

**A store beta** does both, and only the uploading account sees it (SDK docs, Beta Apps). It also gets
the settings in the phone's Connect IQ app. It is an app of its own, with its own app id and saved data.
The steps, from the SDK docs and forum posts, not tried yet:

1. `./build.sh beta`, then upload `bin/HybridRounds-beta.iq` at apps-developer.garmin.com with "Beta App"
   ticked. A beta stays "pending", which doesn't matter.
2. The website has no install button for it. Copy the app's identifier from the end of its address in the
   dashboard and open `https://apps.garmin.com/en-US/apps/<identifier>` on the phone, where the
   Connect IQ app is signed in to the same account. Install it there
   ([forum](https://forums.garmin.com/developer/connect-iq/i/bug-reports/installing-beta-apps-is-almost-impossible-now),
   [forum](https://forums.garmin.com/developer/connect-iq/f/discussion/428418/installing-beta-versions)).
3. Later versions go up as updates of the same beta. On 2026-12-07 and 08 updates didn't reach watches;
   on 2026-12-09 they did again
   ([forum](https://forums.garmin.com/developer/connect-iq/i/bug-reports/developer-beta-updates-not-reaching-the-watch)).

## It can't name the rounds

"Round 1, Round 2" in Garmin Connect can't become "Strength 1, Run 1":

- A data field can add values to the activity, to its laps and to its records, nothing else (SDK docs,
  FitContributor). HIIT writes no laps. Its rounds are `set` and `split` messages, which have no name
  ([hiit-fit-file.md](hiit-fit-file.md)); Garmin Connect numbers them itself.
- They can't be renamed or edited by hand in Garmin Connect either
  ([forum](https://forums.garmin.com/apps-software/mobile-apps-web/f/garmin-connect-mobile-andriod/429479/hiit-how-to-edit-sets)).
- What helps: the saved values are called "Run 1 distance", "Run 2 distance", and the watch shows
  "RUN 1" and "STRENGTH 1" during class.
- Not tried: recording the class as Multisport, with Run and Strength as its parts. That gives up HIIT's
  round list, and every change would be a change of sport.

## It can't name the activity

Garmin Connect names it after the activity on the watch (the file's `sport` message holds that name). So
rename the HIIT copy used for classes: watch face > upper-right button > Activities > the activity >
lower-left button > the activity's settings > Rename
([fēnix 8 manual](https://www8.garmin.com/manuals/webhelp/GUID-EECCAC99-90D6-4AB1-9A3A-EC433D3365E2/EN-US/GUID-3BFA3493-11F9-4CCC-8394-6440CE6A93D7.html)).
Activities after that get the new name.
