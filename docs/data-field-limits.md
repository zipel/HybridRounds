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
The setting's `prompt` has an example with both, 1.50 and 1,50, but the owner's Connect IQ app doesn't show it (2026-12-28).
The owner finds none needed: the field's preset 0.0 shows the format.

On phones that write decimals with a comma, the Connect IQ app has taken 44,0 for a huge number and Garmin
Connect has moved the comma
([bug report](https://forums.garmin.com/developer/connect-iq/i/bug-reports/garmin-connect-iq-decimal-issue),
Android, 2020 to 2021; no word of a fix found). As a safety net, the fields have no limits, and `Settings.number`
gives a value that is too large to be true its decimals back: a run of 10 km or more, a speed of 31 or more.

On the owner's phone (2026-12-28) the field takes no comma, only a point, although Garmin Connect writes decimals with a comma
there. 1.42 and 142 both arrived on the watch as 1.42 km.

## Its saved values show in Garmin Connect only from the store

The run distances were in the activity file, but nowhere in Garmin Connect. Two things are needed:

- `displayInActivitySummary="true"` on each value in `resources/fit.xml` (SDK docs, Activity
  Recording). It was missing until 2026-12-27. `bin/*-fit_contributions.json` shows the result as
  `activity-visible`.
- An install from the Connect IQ store. Garmin Connect takes the values' names from the store's copy of
  the app, so it shows none for a build copied over USB
  ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/231088/fitcontributor-data-not-appearing-in-garmin-connect---can-t-figure-out-how-to-debug)).
  In the file, such a build's app id is all zeros.

Uploading the same file again changes nothing, as the id in it stays zero. Garmin
Connect refuses a second activity with the same start time, so the original would have to be deleted first
([forum](https://forums.garmin.com/apps-software/mobile-apps-web/f/garmin-connect-web/438074/merge-multisport-in-single-activity/2038507)).

The values are whole metres, the total too: Garmin Connect on iPhone has shown a value with decimals rounded
to a whole number ([bug report](https://forums.garmin.com/developer/connect-iq/i/bug-reports/precision-for-ciq-float-fields-at-the-summary-of-the-activity-does-not-work),
2022 to 2025). In the file, runs that didn't take place have the value 65535, FIT's "no value". Garmin Connect
hides them (beta, 2026-12-27).

A store beta did both on 2026-12-27, but the owner dropped betas for the public field on 2026-12-28. What the beta
taught, and how they work, is in the shared notes (`../docs/discoveries.md`, store section). The owner deleted the beta's entry
(2026-12-28), so its values will probably no longer show in the activities recorded with it: a developer who deleted old data
fields reported that ([forum](https://forums.garmin.com/developer/connect-iq/f/discussion/4792/deleting-app), 2017).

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
2026-12-28), which it doesn't let anyone edit for HIIT. The imported copy counts for
challenges and badges as usual (owner, tested many times). The watch keeps its own version.

A copy of the first class was made the same day: the treadmill's distances, also as Garmin's own, and the
rounds named in the `set` messages, whose category (field 7) and exercise (field 8) are there but empty: 52 and 1 for
Treadmill, 29 with no exercise for Total Body (Garmin's FIT profile 21.223). The app id a store app writes into a file isn't the
one in its manifest but the one in its store address, `apps.garmin.com/apps/<id>` (checked 2026-12-28 with another developer's app).
`tools/fit/to_store_app.py` puts it into an edited file, with the values as 1.0.0 saves them.

Garmin Connect's website refused that copy on 2026-12-29 ("An error occurred with your upload"), with the original already
deleted and the file's structure and checksums correct. The same file with fields 7 and 8 of the `set` messages left empty
was imported, in the same browser, Firefox (owner). So the round names caused it. Leave them out of an edited file, and
name the rounds on the website.

The imported class shows everything under Connect IQ on the website (owner's screenshot, 2026-12-29): the total, and the
distance and pace of Runs 1 and 2 ("7:24 min/km"). Runs 3 and 4, which didn't take place, are hidden, their empty pace too.
Garmin's own Distance shows the total as well, and the page names and links the store app.

No Connect IQ program can do that on the watch, researched 2026-12-28:

- Neither a data field nor an app can open or change an activity's file. An app that records its own activity can only
  start, stop, save or discard it, add laps and add fields of its own to the session, laps and records (SDK 9.3.1 docs,
  `ActivityRecording.Session`). Garmin says keeping apps from replacing its own values is on purpose
  ([bug report](https://forums.garmin.com/developer/connect-iq/i/bug-reports/nativenum-field-is-ignored-by-garmin-connect-so-accessories-can-t-be-integrated-properly),
  2023).
- The same goes for a round's exercise: it belongs to the `set` messages, which neither can write. Left are Garmin
  Connect's "Choose an Exercise"; an edited file with the names was refused (2026-12-29).
- Garmin's list has nothing like Strength, Circuit or Floor (2026-12-28). The closest name for a round of mixed exercises
  is "Total Body": a category that has a name of its own in Garmin's texts, but no exercise of that name in the list. So the website may
  offer only its exercises (Burpee and so on); an edited file that had it as a category
  without an exercise, and Treadmill for the runs, was refused (2026-12-29).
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

## Pace per run

Saved for Runs 1 to 4 since 2026-12-28 (owner). A data field gets 32 bytes in the activity's summary (SDK docs,
`createField`): 2 for the total, 2 for each run's distance and 5 for its pace make 30. All eight runs wouldn't fit, and
the owner's classes have four at most.

- It's text ("5:36"), as Garmin Connect on iPhone has rounded decimals to whole numbers
  ([bug report](https://forums.garmin.com/developer/connect-iq/i/bug-reports/precision-for-ciq-float-fields-at-the-summary-of-the-activity-does-not-work),
  2022 to 2025). Always per km, as the unit can't change with the watch's. From 10 minutes on only the minutes, "12".
- It runs from Lap to Lap, without pauses, and follows a typed distance.
- In a class played in the simulator, the file held both paces; the runs that didn't take place had an empty text. How Garmin
  Connect shows the text, and whether it hides the empty ones, needs an install from the store: not seen yet.

## Garmin's default HIIT and strength screen can't be picked as a layout

Asked by the owner on 2026-12-31, from a fēnix 8 47mm screenshot: a zone gauge around heart rate at the top, a large time without a
label, Elapsed and Active Calories side by side, the time of day under a line.

- No way found to choose it for a custom screen. None of the 12 layouts in the SDK's `simulator.json` for this watch has its exact
  look; 5 Fields has the same arrangement (one, one, two, one) with other proportions, lines and labels. Data
  Screens > Add New offers some predefined screens, but not this one (owner's watch, 2026-12-31).
- On the forum, users say Garmin's workout screens can't be customized, only screens of your own added beside them
  ([2024](https://forums.garmin.com/outdoor-recreation/outdoor-recreation/f/fenix-8-series/398828/unable-to-customize-data-screens-for-strength-training-in-fenix-8)).
- Closest copy: 5 Fields with Heart Rate Gauge (under Graphical in the
  [manual](https://www8.garmin.com/manuals-apac/webhelp/fenix8series/EN-SG/GUID-3BA26FB1-AFFA-45C6-AE62-9E49D0757349-8047.html)),
  Timer, Elapsed Time, Active Calories and Time of Day. Not tried on the watch.
- Why it isn't offered: no explanation from Garmin found. A guess: it is drawn as a fixed screen of the activity, not
  built from the layouts.
- If the default screen is removed, Activity Options > Restore Defaults should bring it back, but resets all the activity's
  settings, so custom screens go too
  ([forum](https://forums.garmin.com/outdoor-recreation/outdoor-recreation/f/fenix-8-series/416566/help-with-walking-interface-or-walking-screen),
  a user's advice for Walk).
