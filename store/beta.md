# The store beta: what to answer in the form

A beta is seen only by the account that uploads it. Upload `bin/HybridRounds-beta.iq` (from `./build.sh beta`) at
apps-developer.garmin.com with "Beta App" ticked. The form's questions are the ones the other apps got; which of them a
beta gets isn't known yet (2026-12-27).

| Question | Answer |
|---|---|
| Version | 0.9.2 (as in `manifest.xml`) |
| Category | Gym (data fields have their own list, without Health & Fitness; second choice: Training) |
| Cover image | `store/beta-cover.png` (500 x 500) |
| Screenshot | `store/beta-screenshot.png` (454 x 454) |
| Collects user data | No: nothing leaves the watch |
| ANT+ profiles | No |
| Monetization | No |

Description:

> Private test version. A data field for Garmin's HIIT activity, for classes that mix runs and strength. It names the
> rounds, measures each run's distance and saves it to the activity.

How to get it onto the watch: [docs/data-field-limits.md](../docs/data-field-limits.md#its-saved-values-show-in-garmin-connect-only-from-the-store).
