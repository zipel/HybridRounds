# Store listing

Text for the Connect IQ Store, written 2026-12-28. The owner pastes it into the developer dashboard by hand. The
description names no Garmin app: Garmin's App Review Guidelines don't let a listing use Garmin's marks to sell an app.
Headings in sentence case.

## Store form

- Type: data field. In the store: 1.0.0. Next: 1.1.0, not uploaded yet, set in `manifest.xml`. A new entry, not a beta.
- What's new:

  ```text
  1.1.0:
  - 40 more watches, including Venu 2 and 3, Venu Sq 2, vívoactive 5, Forerunner 165, 255, 265, 955 and 965, fēnix 7 and epix (Gen 2)

  1.0.0: First release
  ```

- Category: Training (owner, 2026-12-28), where the other HIIT fields are (`docs/competitors-data-fields.md`).
- Price: free. Monetization: No (no payment, tips or donation link).
- "Does your app collect user data?": No. The field has no internet permission, so it sends nothing anywhere. What it saves goes
  into the watch's own activity. If the form still takes a privacy link: https://zipel.github.io/hybridrounds/privacy
- ANT+ profiles: No.
- Activity types to associate with the data field: HIIT only (owner, 2026-12-28).
- App Migration ("Allow the app store to add support for newly compatible devices?"): Yes (owner, 2026-12-28).
- Devices: 33 watches in 1.0.0, 73 in 1.1.0, from the `.iq`. Language: English.
- Upload `bin/HybridRounds.iq` from `./build.sh export`.

## Title

Hybrid Rounds - Run & Strength for HIIT Classes

## Short description

For classes that alternate runs and strength: follows your rounds inside the watch's HIIT activity, estimates how far you
ran on the treadmill and saves it with your workout. Free.

## Description for the store form

To paste as is: one line per paragraph and "•" bullets, as web forms break Markdown wrapping and "-" bullets. No
emoji: they have been reported to break submitting. The workout names were added on 2026-12-29 (owner), so people searching for
them find the field. They are trademarks: only in the description, never in the title, and with the "not affiliated" line.

```text
I go to classes that alternate treadmill runs and strength, and my watch never recorded how far I ran. So I made Hybrid Rounds to use it for Barry's, Orangetheory, Hyrox, CrossFit with runs, and any other Run and Strength fitness class or hybrid workout.

It's a data field for the HIIT activity built into your watch. You keep the rounds, heart rate and data screens you're used to, and get the number that was missing: the distance of each run.

Free, with no ads and no account.

During the class
• Run: the distance of this run, in km or miles
• Rest: how long you've rested, and what comes next, such as "Next: Strength 3"
• Strength: the time of this round
• Runs and strength rounds are counted separately, so you always know you're on Run 2 or Strength 3
• Start with a run or with strength. The rounds alternate from there and follow your Lap presses

Run distance without GPS
• Worked out from your steps, your cadence, your height and your usual treadmill speed
• Enter what the treadmill showed for Runs 1 to 4, and the field learns your real step length for the next runs
• Enter it before you save the activity, for example in a rest, and it replaces the estimate in your workout
• Outdoors, it uses GPS distance if GPS is on for the activity

Saved with your workout
• Total run distance
• Distance and pace of Runs 1 to 4

Setting it up
Step 1: In the settings of the HIIT activity on your watch, open the data screens and add Hybrid Rounds. It looks best in a field in the middle of the screen, such as the large one of the 5-field layout.
Step 2: In the field's settings, choose whether your class starts with a run or with strength, and enter your average treadmill speed. You'll find them on the watch in the activity's settings, under Connect IQ Fields, or in the app's settings on your phone.
Step 3: In class, start HIIT, choose Free rather than a timer if your watch asks, and press Lap when a round ends and when the next one begins.

Good to know
• Without GPS, the distance is an estimate, and the first runs can be clearly off. Entering the treadmill's distances corrects it.
• Once an activity is saved, its distances can't be changed. A distance entered later only improves the next classes.
• The runs have their own values in the activity. The activity's own distance stays at 0 without GPS.
• Runs after the fourth count in the total only. Pace is always per km.
• Runs and strength have to alternate. If you also do HIIT without runs, keep a separate copy of the activity for your classes.
• The app is in English.
• Hybrid Rounds is an independent app, not affiliated with or endorsed by Barry's, Orangetheory, Hyrox or CrossFit.

Feel free to contact me with requests on updates and new features!
```

## Images

| Image | Limit | File |
|---|---|---|
| Cover Image (Web/Mobile) | 500 x 500, at most 300 KB | `cover.png` (134 KB), `square.png` scaled down |
| Hero image | 1440 x 720, at most 2048 KB | `hero.png` (479 KB), from `hero.html` |
| Screenshots | at most 150 KB each | `screenshots/`, in the order below (5 to 45 KB) |

Upload the PNG cover; `cover.gif` and `cover.jpg` are only for when the store refuses it ("The icon format is invalid."). Leave
the optional on-device icons at No: the icon comes from the `.iq`. `icon.svg` is its source, copied to
`resources/drawables/launcher_icon.svg`; `icon.png` is the same at 500 x 500.

1. `hybridrounds-1-run.png`: Run 2 and its distance
2. `hybridrounds-2-rest.png`: a rest, with what comes next
3. `hybridrounds-3-strength.png`: a strength round
4. `hybridrounds-4-treadmill.png`: the settings, with the treadmill's distance beside the watch's
5. `hybridrounds-5-entry.png`: entering a distance

Taken in the fēnix 8 47mm simulator on 2026-12-28 with `tools/store-screenshots/run.sh`. Hybrid Rounds is the second field from
the top. The four around it are stand-ins for the watch's own fields, as the simulator can't show those, and all values are made
up. `tools/store-screenshots/hero.sh` renders the hero, square and cover.

## Before submitting 1.1.0

- [x] All 73 watches build without warnings, tests pass on fēnix 8 47mm, fēnix 7, Venu 2, vívoactive 5 and Forerunner 255 (2026-12-30)
- [x] `./build.sh export`: `bin/HybridRounds.iq`, 1.1.0, all 73 watches (2026-12-30)
- [ ] Uploaded by the owner, with the new description and What's new
- [ ] Not checked: any of the 40 new watches in a real HIIT ([older-watches.md](../docs/older-watches.md))

## Before submitting 1.0.0

- [x] Icon, screenshots, hero and cover (2026-12-28)
- [x] All 33 watches build without warnings (2026-12-28)
- [x] Layout seen in the simulator: fēnix 8 47mm, fēnix 8 Solar 47mm, Forerunner 70, Venu X1 (2026-12-28)
- [x] Privacy notice published at https://zipel.github.io/hybridrounds/privacy (2026-12-28)
- [x] `./build.sh export`: `bin/HybridRounds.iq`, 1.0.0, 0.8 MB, all 33 watches (2026-12-28)
- [x] Uploaded by the owner: 1.0.0 (2026-12-28)
- [x] Approved and in the store (2026-12-29): https://apps.garmin.com/apps/a0c59e73-9dfb-40c0-853e-6b5289cd8a5f
- [ ] Not checked: how close the reworked distances are in a class; whether HIIT on the other watches sends the same round events
      and updates steps as often
