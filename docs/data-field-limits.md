# What a data field can't do, found in the first class, 2026-12-27

Four questions from the first class on a fēnix 8, with what is behind each and what Hybrid Rounds does.

## Its settings screens don't redraw themselves

The number screen for the treadmill speed and the run distances stood still on the watch: the digits
and the arrows didn't move, though the values were saved. In a data field's settings on a real watch,
`WatchUi.requestUpdate()` is ignored and nothing else redraws the screen
([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/303652/access-course-data-from-data-field),
[forum](https://forums.garmin.com/developer/connect-iq/f/discussion/339430/is-data-field-appbase-getsettingview-available-on-vivoactive-4s)).
The simulator redraws it about once a second by itself, so it hides this.

A screen is drawn when it opens. So the number screen now closes and opens again at every press
(`NumberDelegate.reopen`). Two other developers found the same way for their data fields' settings:

- [djs2014/whatmetrics](https://github.com/djs2014/whatmetrics), for Edge devices: closes and reopens its
  number screen, as here (`source/menu/numberpicker`, `onNumericinput`).
- [pauljohnston2025/breadcrumb-garmin](https://github.com/pauljohnston2025/breadcrumb-garmin), whose author has a
  Venu 2S: opens an empty screen that closes itself (`source/NumberPicker.mc`, `forceRefresh`). "It
  blinks - but it does work", says the commit of 2025-03-28.

Not tried on the fēnix 8 yet, but opening and closing the number screen both worked there on 2026-12-27.
To see the fault in the simulator, a test copy drew the number screen only once per opening: without
reopening nothing moved, with it every press showed.

Garmin's own menus (`Menu2`) are drawn by the watch and don't have this problem. Picking the numbers from long
lists was built on 2026-12-27 and dropped the same day: the owner wants digits.

## Decimals typed on the phone can go wrong

The phone's settings are number fields to type in, not lists, and which decimal sign works depends on the phone.
So each one shows an example with both, 1.50 and 1,50 (the setting's `prompt`, shown when it's changed; whether
today's Connect IQ app shows it isn't checked yet).

On phones that write decimals with a comma, the Connect IQ app has taken 44,0 for a huge number and Garmin
Connect has moved the comma
([bug report](https://forums.garmin.com/developer/connect-iq/i/bug-reports/garmin-connect-iq-decimal-issue),
Android, 2020 to 2021; no word of a fix found). As a safety net, the fields have no limits, and `Settings.number`
gives a value that is too large to be true its decimals back: a run of 10 km or more, a speed of 31 or more.

## Its saved values show in Garmin Connect only from the store

The run distances were in the activity file, but nowhere in Garmin Connect. Two things are needed:

- `displayInActivitySummary="true"` on each value in `resources/fit.xml` (SDK docs, Activity
  Recording). It was missing until 2026-12-27. `bin/*-fit_contributions.json` shows the result as
  `activity-visible`.
- An install from the Connect IQ store. Garmin Connect takes the values' names from the store's copy of
  the app, so it shows none for a build copied over USB
  ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/231088/fitcontributor-data-not-appearing-in-garmin-connect---can-t-figure-out-how-to-debug)).
  In the file, such a build's app id is all zeros.

Uploading the same file again changes nothing, as the id in it stays zero. A copy with the beta's id written
into it, and even with corrected distances, might show them once the beta is in the store: not tried, and
nothing found about it. Garmin
Connect refuses a second activity with the same start time, so the original would have to be deleted first
([forum](https://forums.garmin.com/apps-software/mobile-apps-web/f/garmin-connect-web/438074/merge-multisport-in-single-activity/2038507)).

The values are whole metres, the total too: Garmin Connect on iPhone has shown a value with decimals rounded
to a whole number ([bug report](https://forums.garmin.com/developer/connect-iq/i/bug-reports/precision-for-ciq-float-fields-at-the-summary-of-the-activity-does-not-work),
2022 to 2025). In the file, runs that didn't take place have the value 65535, FIT's "no value". Garmin Connect
hides them (beta, 2026-12-27).

**A store beta** does both, and only the uploading account sees it (SDK docs, Beta Apps). It also gets
the settings in the phone's Connect IQ app. It is an app of its own, with its own app id and saved data: it
doesn't replace a build copied over USB, both stay in the list of fields. The old one can go with Garmin
Express, once it's off every data screen (README).
The steps, from the SDK docs, the store website and forum posts:

1. `./build.sh beta`, then upload `bin/HybridRounds-beta.iq` at apps-developer.garmin.com with "Beta App"
   ticked. What to answer in the form: [store/beta.md](../store/beta.md). A beta stays "pending", which
   doesn't matter. Uploaded by the owner on 2026-12-27.
2. Install it, one of two ways (neither tried yet):
   - **On the computer:** open the beta in the dashboard (apps.garmin.com/developer/dashboard). Under "Manage Your
     App", press Download, accept the terms, choose the watch, then Confirm Device and Allow. It arrives with the
     next sync. The button is grey while Garmin scans the file. It was gone from December 2025 on; a developer saw
     it again on 2026-12-10
     ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/428418/installing-beta-versions)), and the
     website's code shows it to an app's own developer (2026-12-27).
   - **On the phone:** send yourself the address of the beta's page, without "-developer" if it has that:
     `https://apps.garmin.com/en-US/apps/<identifier>`. Opened on the phone, it leads to the Connect IQ app, which
     has to be signed in to the same account, and to its Install button
     ([forum](https://forums.garmin.com/developer/connect-iq/i/bug-reports/installing-beta-apps-is-almost-impossible-now)).
3. Later versions go up as updates of the same beta. On 2026-12-07 and 08 updates didn't reach watches;
   on 2026-12-09 they did again
   ([forum](https://forums.garmin.com/developer/connect-iq/i/bug-reports/developer-beta-updates-not-reaching-the-watch)).

**A beta can go public by mistake:** from March 2024 to December 2025, eight developers reported that an app they had
uploaded as a beta was in the public store, some of them after an update
([forum](https://forums.garmin.com/developer/connect-iq/f/connect-iq-web-store/407617/my-beta-purpose-only-app-became-public-all-of-a-sudden),
[forum](https://forums.garmin.com/developer/connect-iq/f/discussion/362900/app-marked-as-beta-was-approved-and-published)).
Garmin's team said that shouldn't be possible and asked for examples. Most noticed by an email that the submission was
approved, one only by a user's message. The way out was to remove the app and upload a new beta with a new id.

**From the beta to the release:** a beta can't become the release (the upload form, the SDK docs, and a Garmin employee
in the first thread above). The release is uploaded as a new entry, with the id in `manifest.xml` and without
"Beta App".

- The owner will delete the beta once the release is out (2026-12-27). What that costs: the distances probably no
  longer show in the activities recorded with it. A developer who deleted old data fields reported that for every
  workout recorded with them, though the values were still in the files
  ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/4792/deleting-app), 2017). It fits how it
  works: the names and units come from the app's package in the store. The activities themselves stay. Distances worth
  keeping can go into the activity's notes first.
- On the watch the release starts with its default settings and nothing learned, as saved data belongs to an app id. One
  class with the treadmill's distances entered teaches it again.

## Its saved values can't be changed later

What an app saved in an activity can't be edited, not by the app and not in Garmin Connect.

Garmin Connect also has a Distance of its own among a HIIT activity's stats, 0.00 km in the first class:

- It's there because the watch writes a distance into every record of the file, always 0. HIIT has one only with GPS,
  which is off by default and can be switched on in its settings, for workouts outdoors
  ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/378546/logging-running-drills)). Without GPS the
  watch works out distance for running and walking activities only (fēnix 8 manual).
- It can't be edited for a HIIT activity (owner, on the website, 2026-12-27).
- An app can't fill it: Garmin Connect ignores app values meant to replace its own, such as speed or distance
  ([forum](https://forums.garmin.com/developer/connect-iq/i/bug-reports/please-allow-nativenum-fit-fields-to-override-native-fields-in-garmin-connect)).

The file itself can be changed on a computer and uploaded again, after deleting the original, which has the same start
time. A copy of a short home try was made on 2026-12-28 with other run distances and with Garmin's own distance filled
in (session, splits and records). Imported on the website, Garmin Connect showed that Distance (owner,
2026-12-28), which it doesn't let anyone edit for HIIT. Known costs: an activity uploaded by hand may not count for challenges and badges
([forum](https://forums.zwift.com/t/no-training-effect-in-garmin-connect-for-some-trainings/619745)), and the watch
keeps its own version.

A copy of the first class was made the same day, not imported yet: the treadmill's distances, also as Garmin's own, and the
rounds named in the `set` messages, whose category (field 7) and exercise (field 8) are there but empty: 52 and 1 for
Treadmill, 29 with no exercise for Total Body (Garmin's FIT profile 21.223). The app id an installed beta writes into a file isn't the
one in its manifest, so an edited file needs the one from a file the watch recorded.

No Connect IQ program can do that on the watch, researched 2026-12-28:

- Neither a data field nor an app can open or change an activity's file. An app that records its own activity can only
  start, stop, save or discard it, add laps and add fields of its own to the session, laps and records (SDK 9.3.1 docs,
  `ActivityRecording.Session`). Garmin says keeping apps from replacing its own values is on purpose
  ([bug report](https://forums.garmin.com/developer/connect-iq/i/bug-reports/nativenum-field-is-ignored-by-garmin-connect-so-accessories-can-t-be-integrated-properly),
  2023).
- The same goes for a round's exercise: it belongs to the `set` messages, which neither can write. Left are Garmin
  Connect's "Choose an Exercise" and perhaps an edited file (not tried).
- Garmin's list has nothing like Strength, Circuit or Floor (2026-12-28). The closest name for a round of mixed exercises
  is "Total Body": a category that has a name of its own in Garmin's texts, but no exercise of that name in the list. So the website may
  offer only its exercises (Burpee and so on); in an edited file it would be a category without an exercise. Not tried.
- An app can import a complete FIT file it built itself (`DynamicResource.build`, `TYPE_PERSISTED_CONTENT`), but the docs
  only speak of courses, routes, tracks, waypoints and workouts. No sign found that an activity gets to Garmin Connect
  that way. Undocumented, so not something to build on.

But an activity's totals are written only when it's saved. So the treadmill's distances can be entered until then,
on the watch or the phone, and replace the measured ones (`readEntries` in the view, 2026-12-27). In the simulator,
distances entered after Stop and before Save were in the saved file, with the total. On the owner's
fēnix 8, distances entered during the rest after a run were in the file and in Garmin Connect (2026-12-27):

- During an activity, hold the middle-left button and select the activity's settings (fēnix 8 manual), then
  Connect IQ Fields. On a Forerunner 945 LTE a field goes on working while its settings are open
  ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/303652/access-course-data-from-data-field)).
  A data field can't open a screen by itself, so nothing comes up at a Lap press.
- After Stop, the pause menu has no settings. On the fēnix 7 the lower-right button switches from it to the data
  screens for about 10 seconds
  ([forum](https://forums.garmin.com/outdoor-recreation/outdoor-recreation/f/fenix-7-series/370886/activity-data-screens-timeout-using-back-button-toggle-in-paused-stopped-mode));
  holding the middle-left button there might open them. The watch saves a stopped activity by itself after 30
  minutes ([fēnix 8 manual](https://www8.garmin.com/manuals/webhelp/GUID-EECCAC99-90D6-4AB1-9A3A-EC433D3365E2/EN-US/GUID-996CC115-E86F-4FA9-8C13-1405A9A7485F.html)).
- Settings changed on the phone reach a field that is running (SDK docs, `onSettingsChanged`).

Entered after saving, a distance only corrects the next classes.

## It can't name the rounds

"Round 1, Round 2" in Garmin Connect can't become "Strength 1, Run 1":

- A data field can add values to the activity, to its laps and to its records, nothing else (SDK docs,
  FitContributor). HIIT writes no laps. Its rounds are `set` and `split` messages, which have no name
  ([hiit-fit-file.md](hiit-fit-file.md)); Garmin Connect numbers them itself.
- By hand it may work: on Garmin Connect's website each round of the first class has a line "Choose an Exercise"
  (owner's screenshot, 2026-12-27). Garmin's
  [public list](https://connect.garmin.com/web-data/exercises/Exercises.json) has "Treadmill", "Run" and the strength
  exercises, no names of one's own. The heading "Round 1" stays. Not tried; in January 2026 users still wrote that a
  plain HIIT activity couldn't be edited
  ([forum](https://forums.garmin.com/apps-software/mobile-apps-web/f/garmin-connect-mobile-andriod/429479/hiit-how-to-edit-sets)).
- What helps: the saved values are called "Run 1 distance", "Run 2 distance", and the watch shows
  "RUN 1" and "STRENGTH 1" during class.
- Recording the class as Multisport would give parts with a sport of their own, but the owner wants one activity
  ([multisport.md](multisport.md)).

## It can't name the activity

Garmin Connect names it after the activity on the watch (the file's `sport` message holds that name). So
rename the HIIT copy used for classes: watch face > upper-right button > Activities > the activity >
lower-left button > the activity's settings > Rename
([fēnix 8 manual](https://www8.garmin.com/manuals/webhelp/GUID-EECCAC99-90D6-4AB1-9A3A-EC433D3365E2/EN-US/GUID-3BFA3493-11F9-4CCC-8394-6440CE6A93D7.html)).
Activities after that get the new name.
