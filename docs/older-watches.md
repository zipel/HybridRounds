# Watches before API 5.2.2, 2026-12-30

Version 1.0.0 needed `onTimerSplitStart` (API 5.2.2), HIIT's round events. Older watches don't have it, but a Lap
press reaches a data field on all of them (`onTimerLap`, SDK 9.3.1 docs). So there the field follows Lap presses alone:
round, rest, round. That is how HIIT itself moves on: "press BACK to manually move to the next round or rest"
([Forerunner 255 manual](https://www8.garmin.com/manuals-apac/webhelp/forerunner255series/EN-SG/GUID-C168D49A-93EA-4ECF-A70D-CD1002C9014D-560.html),
the same with LAP in the [epix manual](https://www8.garmin.com/manuals-apac/webhelp/epix/EN-SG/GUID-AE4726F4-8366-466E-8E18-5B3969290EA5-1987.html)).

## Added in 1.1.0

Venu 2, 2 Plus and 2S; Forerunner 165, 255, 255S, their Music versions, 265 and 265S. 256 KB for a data field each.

## Possible with the same code

Each builds with it (the vívoactive 5 warns that its icon gets scaled):

- Venu 3, 3S, Venu Sq 2, Sq 2 Music, vívoactive 5
- Forerunner 955, 965
- fēnix 7 and 7 Pro (all sizes), epix (Gen 2) and epix Pro
- MARQ (Gen 2), D2 Air X10, D2 Mach 1, Descent G2, Descent Mk3, Approach S50, S70

## Not possible, or not checked

- Only 32 KB for a data field: Forerunner 55, 245, first Venu, Venu Sq, vívoactive 4, Instinct 2, Instinct 3 Solar, Instinct E.
  The field's `.prg` alone is 20 to 30 KB.
- Forerunner 245 Music, 745, 945 and fēnix 6 Pro have 128 KB but only API 3.3 to 3.4. Not tried.

## Checked, and not

- In the simulator: the unit tests on a Venu 2 and a Forerunner 255, and the text widths in each layout's full-width
  slots on Venu 2, 2S, Forerunner 165, 255, 255S, 265, 265S. The slot in the middle fits everywhere. The top and bottom ones
  can be cut by the round edge. Venu 2 and Forerunner 165 have no layout with more than 4 fields.
- **Not checked on a real watch**: that HIIT there takes a Connect IQ field, that its Lap press reaches the field at every round
  and rest, what happens in HIIT's timers (AMRAP, EMOM, Tabata) when the watch moves on by itself, and how often the step
  count updates ([cadence-and-steps.md](cadence-and-steps.md)). A missed press would swap runs and rests from there on.
