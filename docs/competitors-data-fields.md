# Competing data fields, 2026-12-20

Connect IQ store data fields close to Hybrid Rounds: a free data field inside Garmin's own HIIT
activity that follows Run and Strength rounds and measures run distance. Plan (owner,
2026-12-20): the data field stays free, and a paid app with more features comes later. The paid
app gets its own competitor research then; the apps found on 2026-12-19 are in
[research.md](research.md).

How: the store's search API (the one its website uses),
`apps.garmin.com/api/appsLibraryExternalServices/api/asw/apps/keywords?keywords=<words>&startPageIndex=0&pageSize=30&sortType=mostRelevant`,
for 20 searches (hiit, hiit distance, treadmill distance, run strength, hybrid, hyrox, crossfit,
barry's, orangetheory, interval run, class run, run distance, workout rounds, rounds, circuit,
bootcamp, f45, treadmill, strength run). `typeId` 4 is a data field. Of 1,145 results, 152 were
data fields and 99 matched the topic. Downloads are the store's ranges (1, 10, 100, 1,000...).
Read from the store listings only; none was tried on a watch.

## Closest: run + strength inside one activity

| Data field | Developer | Downloads | Price | Updated | Activity | Run distance |
|---|---|---|---|---|---|---|
| [ROX STAR Cockpit](https://apps.garmin.com/apps/899e4a9b-a91f-48c4-91bb-4afa3c8b7034) | BigBosonLab | 10 | Free | 2026-12-11 | HIIT | Yes, GPS or own stride indoors |
| [Hyrox Field](https://apps.garmin.com/apps/a29341df-c668-4e41-87ac-e3bc56718e50) | MaxInteractiveStudio | 100 | Free (PayPal tip) | 2026-09-30 | Run / Cardio | GPS |
| [Evolve5 Training](https://apps.garmin.com/apps/c41948ed-06af-4b8b-b364-fef43efaeea4) | Evolve5 | 10 | Free | 2026-12-10 | Run, Treadmill, Strength | Lap pace and distance |
| [Race Pacer for HYROX](https://apps.garmin.com/apps/39f2b719-5b90-4df4-8eda-7e5394e05bef) | City42K | 1 | Free | 2026-12-05 | Any | Lap pace; treadmill mode |
| [HYROX Pro - Race Pacer](https://apps.garmin.com/apps/6216bf0c-b5f5-4e9a-8119-5b9809cbfc3d) | City42K | 1 | Free | 2026-12-17 | Any | Same, with animated stations |
| [Compromised Run Pacer](https://apps.garmin.com/apps/dcb4a3b0-4910-4b93-a191-a8a9129f2868) | RiversideArt | 1 | Paid | 2026-12-05 | Run | Pace on/ahead/behind |

- **ROX STAR Cockpit** is the nearest to Hybrid Rounds. It runs on a screen of Garmin's HIIT
  activity, shows a heart rate gauge in zone colours, the current step and its timer, the next
  step, and run pace. Indoors it turns steps into distance with your own stride, which it learns
  outdoors from GPS at each cadence ("~" marks an estimate). It writes the pace of the first 8
  runs to Garmin Connect's Connect IQ section. But it is a companion to the ROX STAR app, which
  builds a HYROX workout and starts HIIT; the steps come from that workout, Lap moves on. Only
  Venu 4 and vívoactive 6. Not affiliated with HYROX, as its listing says.
- **Hyrox Field**: race tracker for the HYROX format (Run 1-8, Roxzone, 8 named stations, Lap
  to move on), with target-time pacing. Runs inside Run or Cardio, not HIIT.
- **Evolve5 Training**: reads the watch's workout (from the Evolve5 app) and shows run pace on
  runs and what to do on stations ("run-station-run"), a ring for rounds or sets. Dutch screen.
- **City42K's two pacers**: HYROX race plans (16 segments, ahead/behind in green/red), every lap
  named in Garmin Connect (Run 1, SkiErg...), a treadmill mode that gives the speed to set.

All of these are made for HYROX races or a workout planned in a phone app. None is a generic
"start with Run or Strength, then alternate" field for any class, and only ROX STAR uses HIIT.

## Strength and HIIT fields (no run distance)

| Data field | Developer | Downloads | Price | Updated | What it does |
|---|---|---|---|---|---|
| [FocusGym](https://apps.garmin.com/apps/bdcf365f-271e-4fea-a6ba-bb06c08158ec) | Logan | 50,000 | Free | 2026-11-25 | Rest timer from heart rate recovery, in Strength (rated 4.5, 53 reviews) |
| [HIIT Field](https://apps.garmin.com/apps/f166a36b-b636-4a7f-9d54-2ac449b611b8) | Dyrts | 10,000 | Free | 2026-08-28 | HIIT interval timer |
| [HIIT Timer (DataField)](https://apps.garmin.com/apps/ce04a77c-274e-4010-af6d-4a3cf1cc8f65) | GDCSoft | 1,000 | Paid (first workout free) | 2026-08-28 | HIIT timer |
| [Strength Set Counter](https://apps.garmin.com/apps/cc20fbd0-dab5-4a1c-b353-8f0b2c366653) | neekless | 1,000 | Free | 2025-07-04 | Current set number |
| [Strength Compagnon](https://apps.garmin.com/apps/28c74059-a429-4be3-87d0-e2df0d95303e) | Dyrts | 1,000 | Free | 2026-08-28 | Strength helper |
| [Biometrix Strength](https://apps.garmin.com/apps/c29a6b95-30d5-4cf9-a738-f89ac79d545f) | JFace | 1 | Free | 2026-12-13 | HR-guided rest in Strength, HIIT or Cardio |
| [Better HIIT Datafield](https://apps.garmin.com/apps/555a2707-a261-446c-a280-c9b381d874c7) | jakabadambalazs | 10 | Free | 2025-12-21 | Exercise names from workout notes; listing says "DO NOT INSTALL", bug fix pending |

**HIIT Field** up close (2026-12-28, its [developer's page](https://dyrts.fr/en/garmin-app/hiit/) and the store's data; not tried): a
countdown timer that can go in any activity. You set the plan beforehand: warm-up, hard and easy seconds, repeats, a pause, cool-down.
It announces each phase with sound, vibration and colour. It doesn't mention distance or run and strength rounds, and it has no
permission to save values to the activity. Released in 2020, rated 3.8 by 5 people. It answers "when do I switch?", Hybrid Rounds
"how far did I run?", so it's no direct rival.

FocusGym shows that a free, well-made data field for gym sessions can reach 50,000 downloads.

## Distance across mixed activities

- [Swimrun Total Distance](https://apps.garmin.com/apps/1120633f-1ba7-471e-b997-5e8711ba9b49)
  (10, free) and [Multisport distance v2](https://apps.garmin.com/apps/b83c8965-ab76-4ac6-a6c6-d9838e497e57)
  (10, free): total distance across sports in a multisport activity.
- [Hamster Wheel Data Field](https://apps.garmin.com/apps/b6dc28c5-cf34-44bc-b95c-80e4ba23d226)
  (1, free, 2026-12-16): reads a Bluetooth treadmill's own pace and distance inside Garmin's
  Treadmill or Indoor Run, and adds them to Garmin Connect. Other treadmill-link fields:
  FTMSTreadmill (paid, 1,000), Fitness7 Treadmill Link, TreadmillBridge.

## Store categories, 2026-12-28

From the store's public data. The HIIT fields are in Training: HIIT Field, HIIT Timer, Better HIIT Datafield, Pyramid HIIT. The
run + strength fields are spread out: Training (Evolve5 Training, Compromised Run Pacer), Running (Hyrox Field, HYROX Pro), Gym
(ROX STAR Cockpit), and an unnamed one (id 176, Race Pacer for HYROX). Fields for strength only are in Gym (FocusGym, Strength Set
Counter, Strength Compagnon, Biometrix). So Hybrid Rounds goes in Training (owner).

## What this means for Hybrid Rounds

- **Gap:** no free, generic run + strength field for Garmin's HIIT that works for any class
  without a phone app or planned workout. ROX STAR is closest but needs its app, is HYROX only and
  runs on 2 watches.
- **Ideas seen in rivals:** learning stride length outdoors to improve indoor distance (ROX
  STAR); a compact view when placed in a small slot (ROX STAR); a ring counting rounds (Evolve5,
  City42K); runs named in Garmin Connect (City42K writes laps; a data field can't, so check how).
- **For the paid app later:** HYROX race plans, station targets and named laps are already
  covered by free fields (City42K, Hyrox Field), so a paid app needs more than that.
- **Name:** several use "HYROX" in the name; avoid it (trademark). "Hybrid" is taken in
  "Hybrid Smash", "Hyrox Race Tracker - Hybrid Race" and "Compromised Run Pacer - Hybrid Race
  Training".
- City42K's listing says it saves "every lap ... with its name" from a data field. A data field
  can add its own values to each lap (FitContributor's lap fields), so it most likely writes a
  lap value such as a segment name or number beside Garmin's laps. Hybrid Rounds could do the
  same per round ("Run 2", distance), but HIIT's round list is made of splits, and Garmin Connect
  may not show lap values there: test it before promising it.
