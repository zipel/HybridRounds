import Toybox.Activity;
import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// Rounds, distance, calibration and settings, run with ./build.sh test. Drawing isn't tested.
(:test)
module Tests {
    // Follows round events, whether or not the watch the tests run on has them.
    function view(strengthFirst as Boolean) as HybridRoundsView {
        Application.Properties.setValue("StartWith", strengthFirst ? 1 : 0);
        var v = new HybridRoundsView(false);
        v.roundEvents = true;
        return v;
    }

    function expect(logger as Test.Logger, v as HybridRoundsView, label as String, value as String) as Boolean {
        var t = v.phaseTexts();
        logger.debug(t[0] + " | " + t[1]);
        return t[0].find(label) == 0 && t[1].equals(value);
    }

    (:test)
    function runFirstWithRoundEvents(logger as Test.Logger) as Boolean {
        var v = view(false);
        var ok = expect(logger, v, "START WITH", "Run");
        v.onTimerStart();
        v.onRoundEvent(false); // first round's own event
        ok = ok && expect(logger, v, "RUN 1", "0.00");
        v.onRoundEvent(true);
        ok = ok && expect(logger, v, "REST · NEXT: STRENGTH 1", "0:00");
        v.onRoundEvent(false);
        ok = ok && expect(logger, v, "STRENGTH 1", "0:00");
        v.onRoundEvent(true);
        ok = ok && expect(logger, v, "REST · NEXT: RUN 2", "0:00");
        v.onRoundEvent(false);
        ok = ok && expect(logger, v, "RUN 2", "0.00");
        return ok;
    }

    (:test)
    function strengthFirstNoRests(logger as Test.Logger) as Boolean {
        var v = view(true);
        var ok = expect(logger, v, "START WITH", "Strength");
        v.onTimerStart();
        ok = ok && expect(logger, v, "STRENGTH 1", "0:00");
        // Back-to-back active rounds with no rest between them.
        v.onRoundEvent(false);
        ok = ok && expect(logger, v, "STRENGTH 1", "0:00");
        v.onRoundEvent(false);
        ok = ok && expect(logger, v, "RUN 1", "0.00");
        v.onTimerReset();
        ok = ok && expect(logger, v, "START WITH", "Strength");
        return ok;
    }

    // Rest shows at the Lap press itself, as HIIT sends no event for it. Other events that could
    // follow the press don't upset the rounds.
    (:test)
    function restAtLapPress(logger as Test.Logger) as Boolean {
        var v = view(true);
        v.onTimerStart();
        v.onTimerLap();
        var ok = expect(logger, v, "REST · NEXT: RUN 1", "0:00");
        v.onRoundEvent(true); // a rest event after all
        ok = expect(logger, v, "REST · NEXT: RUN 1", "0:00") && ok;
        v.onRoundEvent(false);
        ok = expect(logger, v, "RUN 1", "0.00") && ok;
        v.onTimerLap(); // the press the event belongs to
        ok = expect(logger, v, "RUN 1", "0.00") && ok;

        // Straight from one round to the next, the press before the event.
        v = view(false);
        v.onTimerStart();
        v.onTimerLap();
        v.onRoundEvent(false);
        return expect(logger, v, "STRENGTH 1", "0:00") && ok;
    }

    // Watches before API 5.2.2 have no round events: every Lap press moves on at once.
    (:test)
    function lapPressesOnly(logger as Test.Logger) as Boolean {
        var v = view(false);
        v.roundEvents = false;
        v.onTimerStart();
        var ok = expect(logger, v, "RUN 1", "0.00");
        v.onTimerLap();
        ok = expect(logger, v, "REST · NEXT: STRENGTH 1", "0:00") && ok;
        v.onTimerLap();
        ok = expect(logger, v, "STRENGTH 1", "0:00") && ok;
        v.onTimerLap();
        ok = expect(logger, v, "REST · NEXT: RUN 2", "0:00") && ok;
        v.onTimerLap();
        return expect(logger, v, "RUN 2", "0.00") && ok;
    }

    // The watch's own split types, on watches that have them.
    (:test, :typecheck(false))
    function splitTypes(logger as Test.Logger) as Boolean {
        if (!(Activity has :SplitInfo)) {
            return true;
        }
        var v = view(true);
        v.onTimerStart();
        var s = new Activity.SplitInfo();
        s.splitType = SplitInfo.SPLIT_TYPE_ROUND_REST;
        v.onTimerSplitStart(s);
        var ok = expect(logger, v, "REST · NEXT: RUN 1", "0:00");
        s.splitType = SplitInfo.SPLIT_TYPE_WORKOUT_ROUND; // HIIT's own
        v.onTimerSplitStart(s);
        return expect(logger, v, "RUN 1", "0.00") && ok;
    }

    // The phase's time, rounded to the nearest second of the activity timer.
    (:test)
    function phaseTimeFollowsTimer(logger as Test.Logger) as Boolean {
        var v = view(true);
        v.onTimerStart();
        // Timer (ms) when the phase began, timer now, time shown.
        var cases = [[0, 200, "0:00"], [0, 32900, "0:33"], [0, 38200, "0:38"], [0, 58100, "0:58"],
            [63700, 63900, "0:00"], [63700, 64900, "0:01"], [63700, 129000, "1:05"]];
        var ok = true;
        for (var i = 0; i < cases.size(); i++) {
            var c = cases[i];
            v.startPhaseClock(c[0] as Number);
            v.updateClock(c[1] as Number);
            ok = expect(logger, v, "STRENGTH 1", c[2] as String) && ok;
        }
        return ok;
    }

    // HIIT on a fenix 8 sends the first round event before onTimerStart: the workout must still
    // begin properly, and only once.
    (:test)
    function roundEventBeforeStart(logger as Test.Logger) as Boolean {
        resetCalibration();
        saveClass([[800.0, 0.0, [0, 0, 800, 0, 0]]]);
        var v = view(true);
        Application.Properties.setValue("Run1", 0.88);
        Application.Properties.setValue("StartWith", 0); // changed without telling the view
        v.onRoundEvent(false);
        v.onTimerStart();
        var ok = expect(logger, v, "RUN 1", "0.00");
        ok = ok && near(Settings.number("Run1"), 0.0) && near(v.stepLength(165), 1.1);
        v.onRoundEvent(false);
        ok = ok && expect(logger, v, "STRENGTH 1", "0:00");
        resetCalibration();
        return ok;
    }

    function near(a as Float, b as Float) as Boolean {
        return (a - b).abs() < 0.001;
    }

    // a is within this share of b.
    function within(a as Float?, b as Float, share as Float) as Boolean {
        return a != null && (a - b).abs() <= b * share;
    }

    function resetCalibration() as Void {
        Application.Storage.deleteValue("bandLengths");
        Application.Storage.deleteValue("bandCounts");
        for (var i = 1; i <= 4; i++) {
            Application.Properties.setValue("Run" + i, 0.0);
        }
        Application.Storage.deleteValue("lastRuns");
    }

    // Keeps runs as the last class's: [metres, walked, steps per band], [metres] for GPS, or
    // [steps, average cadence] as saved before 2026-12-27.
    function saveClass(runs as Array) as Void {
        Calibration.saveLastClass(runs as Array<Array<Application.Storage.ValueType>?>);
    }

    // The next workout starts, with these distances entered (km).
    function enter(kms as Array<Float>) as Void {
        for (var i = 0; i < kms.size(); i++) {
            Application.Properties.setValue("Run" + (i + 1), kms[i]);
        }
        Calibration.apply(1000.0, 165.0, 12.0);
    }

    // Step length at a cadence, with the usual speed given, for an own average cadence of 165.
    function step(cadence as Number, speedKmh as Float) as Float {
        return Calibration.stepLength(Calibration.lengths(), cadence, 165.0, speedKmh);
    }

    // Cadence bands: under 150, 150s, 160s, 170s, 180 and over (steps per minute).
    (:test)
    function calibrationPerRun(logger as Test.Logger) as Boolean {
        resetCalibration();
        enter([] as Array<Float>);
        // Nothing learned: the starting estimate.
        var ok = near(step(165, 12.0), Stride.length(165, 165.0, 12.0));

        // Last class: Run 1 with 800 steps in the 160s; Run 2 with 900 in the 170s and 30 m of
        // walking; Run 3 measured by GPS; no Run 4.
        saveClass([[800.0, 0.0, [0, 0, 800, 0, 0]], [1020.0, 30.0, [0, 0, 0, 900, 0]], [1000.0]]);
        ok = ok && within(Calibration.measured(0), 800.0, 0.001) && within(Calibration.measured(1), 1020.0, 0.001)
            && within(Calibration.measured(2), 1000.0, 0.001) && Calibration.measured(3) == null;
        // The treadmill: 1.10 m a step in Run 1, 1.30 m in Run 2 without its walking.
        enter([0.88, 1.20, 1.0, 1.0] as Array<Float>);
        logger.debug("165: " + step(165, 12.0) + " 175: " + step(175, 12.0) + " 155: " + step(155, 12.0));
        ok = ok && near(step(165, 12.0), 1.1) && near(step(175, 12.0), 1.3);
        // All entries are cleared, also those of a GPS run and of a run that wasn't there.
        for (var i = 1; i <= 4; i++) {
            ok = ok && near(Application.Properties.getValue("Run" + i) as Float, 0.0);
        }

        // Learned lengths don't change with the usual speed setting.
        ok = ok && near(step(165, 9.0), 1.1) && near(step(175, 15.0), 1.3);
        // A band with nothing learned (150s): the estimate there, scaled the way the nearest
        // learned band (160s, middle 165) differs from its estimate.
        ok = ok && near(step(155, 12.0), Stride.length(155, 165.0, 12.0) * 1.1 / Stride.length(165, 165.0, 12.0));

        // Entering again without a new class changes nothing.
        enter([0.4] as Array<Float>);
        ok = ok && near(step(165, 12.0), 1.1);

        // Next class, 1000 steps in the 160s: 1.2 km. The band averages 1.1 and 1.2.
        saveClass([[1100.0, 0.0, [0, 0, 1000, 0, 0]]]);
        enter([1.2] as Array<Float>);
        ok = ok && near(step(165, 12.0), 1.15);

        // Two paces in one run, 10% short: both stretch by the same share. The few steps in the
        // 180s say nothing.
        saveClass([[1.0, 0.0, [0, 0, 500, 500, 40]]]);
        var at185 = step(185, 12.0);
        enter([1.1 * (500 * 1.15 + 500 * 1.3 + 40 * at185) / 1000.0] as Array<Float>);
        logger.debug("two paces 165: " + step(165, 12.0) + " 175: " + step(175, 12.0));
        ok = ok && near(step(165, 12.0), (1.15 * 2 + 1.15 * 1.1) / 3.0)
            && near(step(175, 12.0), (1.3 + 1.3 * 1.1) / 2.0) && near(Calibration.lengths()[4], 0.0);

        // A typo (0.12 for 1.2: 0.12 m a step) is ignored.
        var at165 = step(165, 12.0);
        saveClass([[1100.0, 0.0, [0, 0, 1000, 0, 0]]]);
        enter([0.12] as Array<Float>);
        ok = ok && near(step(165, 12.0), at165);

        // Runs saved before 2026-12-27: their average step serves for every band, until a class
        // with bands says more.
        resetCalibration();
        saveClass([[1500, 140], [1500, 150]]);
        ok = ok && Calibration.measured(0) == null;
        enter([1.5, 1.65] as Array<Float>); // 1.05 m a step
        ok = ok && near(step(145, 12.0), 1.05) && near(step(185, 12.0), 1.05);
        saveClass([[1000.0, 0.0, [0, 0, 1000, 0, 0]]]);
        enter([1.2] as Array<Float>);
        ok = ok && near(step(165, 12.0), 1.2) && near(step(185, 12.0), 1.05);

        resetCalibration();
        enter([] as Array<Float>);
        ok = ok && near(step(175, 12.0), Stride.length(175, 165.0, 12.0));
        return ok;
    }

    // Seconds at a cadence, for measure(). Returns the watch's step count after them.
    function go(v as HybridRoundsView, count as Float, secs as Number, cadence as Number, timerRuns as Boolean) as Float {
        for (var i = 0; i < secs; i++) {
            count += cadence / 60.0;
            v.measure(count.toNumber(), 0.0, timerRuns);
        }
        return count;
    }

    // A short class, second by second: Run 1, Rest, Strength 1, Rest, Run 2. The runs have standing,
    // three paces and walking. Returns what the field measured for the runs, in metres.
    function shortClass(logger as Test.Logger) as Array<Float?> {
        var v = view(false);
        var c = go(v, 5000.0, 12, 40, true); // before the start: not counted
        v.onTimerStart();
        c = go(v, c, 10, 0, true);
        c = go(v, c, 30, 155, true);
        c = go(v, c, 30, 165, true);
        c = go(v, c, 30, 178, true);
        c = go(v, c, 20, 112, true);
        v.onTimerStop();
        var run1 = Calibration.measured(0);
        c = go(v, c, 30, 165, false); // running on while the watch is paused: not counted
        v.onRoundEvent(true);
        c = go(v, c, 20, 110, true); // nor walking off in Rest
        v.onRoundEvent(false);
        c = go(v, c, 20, 60, true); // nor in Strength
        v.onRoundEvent(true);
        v.onRoundEvent(false);
        c = go(v, c, 40, 165, true);
        c = go(v, c, 40, 178, true);
        c = go(v, c, 20, 185, true);
        v.onTimerStop();
        var runs = [Calibration.measured(0), Calibration.measured(1)] as Array<Float?>;
        logger.debug("run 1 " + run1 + " " + runs);
        return run1 != null && within(runs[0], run1, 0.0) ? runs : [null, null] as Array<Float?>;
    }

    // Uncalibrated, the distance follows the speed setting. Once the treadmill's distances are
    // entered, the same runs come out right in the next class.
    (:test)
    function calibrationInTheNextClass(logger as Test.Logger) as Boolean {
        resetCalibration();
        Application.Properties.setValue("UsualSpeed", 9.0); // 2.5 m a second
        var v = view(false);
        v.onTimerStart();
        go(v, 100.0, 600, 160, true);
        v.onTimerStop();
        logger.debug("run of 10 minutes at 9 km/h: " + Calibration.measured(0));
        var ok = within(Calibration.measured(0), 1500.0, 0.05);

        // This runner does 8.3 km/h at 155 steps a minute, 10 at 165, 12.5 at 178 and 13.9 at 185,
        // and walks at 4.8. The runs of shortClass are then this long on the treadmill:
        var real1 = (30 * 8.3 + 30 * 10.0 + 30 * 12.5 + 20 * 4.8) / 3.6;
        var real2 = (40 * 10.0 + 40 * 12.5 + 20 * 13.9) / 3.6;
        Application.Storage.deleteValue("lastRuns");
        var first = shortClass(logger);
        Application.Properties.setValue("Run1", real1 / 1000.0);
        Application.Properties.setValue("Run2", real2 / 1000.0);
        var second = shortClass(logger);
        logger.debug("treadmill " + real1 + " " + real2);
        ok = ok && !within(first[1], real2, 0.05); // there is something to correct
        ok = ok && within(second[0], real1, 0.03) && within(second[1], real2, 0.03);
        ok = ok && near(Settings.number("Run1"), 0.0) && near(Settings.number("Run2"), 0.0);

        Application.Properties.setValue("UsualSpeed", 10.0);
        resetCalibration();
        return ok;
    }

    function set(run as Number, km as Float) as Void {
        Application.Properties.setValue("Run" + run, km);
    }

    // A run's pace as saved: at most 4 characters, as there's no room for more.
    (:test)
    function paceOfARun(logger as Test.Logger) as Boolean {
        var v = view(false);
        // Metres, milliseconds, pace.
        var cases = [[1500.0, 504000, "5:36"], [1000.0, 359600, "6:00"], [1000.0, 599400, "9:59"], [1000.0, 599600, "10"],
            [400.0, 300000, "13"], [1000.0, 185000, "3:05"], [49.0, 20000, ""], [60.0, 600000, ""], [1000.0, 0, ""]];
        var ok = true;
        for (var i = 0; i < cases.size(); i++) {
            var pace = v.paceText(cases[i][0] as Float, cases[i][1] as Number);
            logger.debug("pace " + pace);
            ok = ok && pace.equals(cases[i][2] as String) && pace.length() <= 4;
        }
        return ok;
    }

    // Distances entered before the workout is saved go into the activity, and teach the next runs.
    (:test)
    function entriesBeforeSaving(logger as Test.Logger) as Boolean {
        resetCalibration();
        Application.Properties.setValue("UsualSpeed", 9.0);
        var v = view(false);
        v.onTimerStart();
        set(1, 0.7); // typed during the run: not about a finished one yet
        var c = go(v, 100.0, 120, 165, true);
        v.readEntries();
        var measured = v.runMetres(0);
        var before = v.stepLength(165);
        set(1, 0.0);
        v.onRoundEvent(true);
        v.readEntries();
        logger.debug("run measured " + measured + ", in the settings " + Settings.numberText("Run1"));
        var ok = measured > 250.0 && measured < 400.0 && near(v.runMetres(0), measured)
            && Settings.numberText("Run1").find("Watch: ") == 0;

        // Entered, corrected, taken back.
        set(1, 0.5);
        v.readEntries();
        ok = ok && near(v.runMetres(0), 500.0) && v.stepLength(165) > before * 1.2;
        set(1, 0.4);
        v.loadSettings(); // as after a change on the phone
        var after = v.stepLength(165);
        ok = ok && near(v.runMetres(0), 400.0) && after > before && after < before * 1.6;
        set(1, 0.0);
        v.readEntries();
        ok = ok && near(v.runMetres(0), measured) && near(v.stepLength(165), before);
        set(1, 0.4);
        v.readEntries();
        ok = ok && near(Calibration.lengths()[2], 0.0); // nothing is kept yet

        // Run 2: an entry from before it is dropped, one from during it waits, and stopping the timer
        // ends the run too.
        v.onRoundEvent(false);
        v.onRoundEvent(true);
        set(2, 0.9);
        v.onRoundEvent(false);
        ok = ok && near(Settings.number("Run2"), 0.0) && near(Settings.number("Run1"), 0.4);
        c = go(v, c, 120, 165, true);
        logger.debug("run 2 measured " + v.runMetres(1) + " after 0.4 km for Run 1");
        ok = ok && within(v.runMetres(1), 400.0, 0.03); // the same run, now measured right
        set(2, 0.45);
        v.readEntries();
        ok = ok && v.runMetres(1) < 420.0;
        v.onTimerStop();
        v.readEntries();
        ok = ok && near(v.runMetres(1), 450.0) && near(v.runMetres(0), 400.0);

        // Saved. The next workout starts: both entries are learned for good and cleared.
        v.onTimerReset();
        ok = ok && Settings.numberText("Run2").find("0.45 km (watch 0.") == 0;
        v.onTimerStart();
        logger.debug("run lengths learned " + Calibration.lengths() + " " + Calibration.counts());
        ok = ok && near(Settings.number("Run1"), 0.0) && near(Settings.number("Run2"), 0.0)
            && Calibration.counts()[2] == 2 && Calibration.lengths()[2] > after;
        Application.Properties.setValue("UsualSpeed", 10.0);
        resetCalibration();
        return ok;
    }

    // Cadence from the step count of the last 10 seconds.
    (:test)
    function cadenceFromSteps(logger as Test.Logger) as Boolean {
        var c = new StepCadence();
        var ok = c.add(9000) == 0 && c.perMinute() == 0;
        ok = ok && c.add(9003) == 3 && c.perMinute() == 180;
        for (var i = 1; i <= 30; i++) {
            c.add(9003 + i * 8 / 3);
        }
        logger.debug("160 a minute: " + c.perMinute());
        ok = ok && (c.perMinute() - 160).abs() <= 6;
        ok = ok && c.add(4) == 0 && c.add(7) == 3; // midnight: the watch counts from 0 again
        for (var i = 0; i < 10; i++) {
            c.add(7);
        }
        return ok && c.perMinute() == 0;
    }

    // Entering a number on the watch: the digits, where they start and how they move.
    // Assumes the simulator shows km (Settings > Units Display: metric).
    (:test)
    function numberEntry(logger as Test.Logger) as Boolean {
        resetCalibration();
        var ok = true;
        // Every value comes back from its digits.
        for (var h = 0; h <= 999; h += 7) {
            ok = ok && near(Settings.fromDigits(Settings.toDigits("Run1", h / 100.0)), h / 100.0);
        }
        for (var t = 30; t <= 309; t += 3) {
            var d = Settings.toDigits("UsualSpeed", t / 10.0);
            ok = ok && d[0] == t / 10 && d[1] == t % 10 && near(Settings.fromDigits(d), t / 10.0);
        }

        // A run with nothing measured starts at 0.00. 1.05: up 1, next, next, down 5 (round past 0).
        var n = new NumberEntry("Run1");
        ok = ok && near(n.value(), 0.0) && n.at == 0 && !n.move(-1);
        n.change(1);
        ok = ok && n.move(1) && n.move(1);
        for (var i = 0; i < 5; i++) {
            n.change(-1);
        }
        logger.debug("1.05: " + n.digits + " at " + n.at);
        ok = ok && !n.move(1) && near(n.value(), 1.05) && n.move(-1) && n.at == 1;

        // The watch measured 1.234 km: the digits start there. Once 1.57 is entered, at that.
        saveClass([[1234.0, 0.0, [0, 0, 1300, 0, 0]]]);
        ok = ok && Settings.numberText("Run1").equals("Watch: 1.23 km") && near(new NumberEntry("Run1").value(), 1.23);
        ok = ok && Settings.numberText("Run2").equals("Not entered") && near(new NumberEntry("Run2").value(), 0.0);
        Application.Properties.setValue("Run1", 1.57);
        ok = ok && Settings.numberText("Run1").equals("1.57 km (watch 1.23)") && near(new NumberEntry("Run1").value(), 1.57);

        // The speed stays within 3 to 30.
        Application.Properties.setValue("UsualSpeed", 30.0);
        n = new NumberEntry("UsualSpeed");
        n.change(1);
        ok = ok && near(n.value(), 3.0);
        n.change(-1);
        ok = ok && near(n.value(), 30.0);

        // Taps, on a screen 454 high: the arrows are at 145 and 309.
        ok = ok && NumberEntry.tapped(145, 454) == 1 && NumberEntry.tapped(227, 454) == 0
            && NumberEntry.tapped(309, 454) == -1;

        new SettingsMenu(); // builds without errors
        Application.Properties.setValue("UsualSpeed", 10.0);
        resetCalibration();
        return ok;
    }

    // Numbers typed on the phone, also when it has lost the decimal comma.
    (:test)
    function numbersFromThePhone(logger as Test.Logger) as Boolean {
        var ok = true;
        var runs = [[1.5, 1.5], [15.0, 1.5], [150.0, 1.5], [1500.0, 1.5], [1500000.0, 1.5], [0.93, 0.93], [9.99, 9.99],
            [0.0, 0.0], [-1.5, 0.0], [1.0e30, 0.0]];
        for (var i = 0; i < runs.size(); i++) {
            Application.Properties.setValue("Run1", runs[i][0] as Float);
            ok = ok && near(Settings.number("Run1"), runs[i][1] as Float);
        }
        var speeds = [[8.5, 8.5], [85.0, 8.5], [8500.0, 8.5], [10.0, 10.0], [100.0, 10.0], [12.0, 12.0], [120.0, 12.0], [30.0, 30.0]];
        for (var i = 0; i < speeds.size(); i++) {
            Application.Properties.setValue("UsualSpeed", speeds[i][0] as Float);
            ok = ok && near(Settings.number("UsualSpeed"), speeds[i][1] as Float);
        }
        Application.Properties.setValue("Run1", 1500.0);
        logger.debug("typed 1500: " + Settings.numberText("Run1"));
        ok = ok && Settings.numberText("Run1").equals("1.50 km");
        Application.Properties.setValue("UsualSpeed", 10.0);
        resetCalibration();
        return ok;
    }

    // An entry stays until the next workout starts.
    (:test)
    function entryStaysUntilNextWorkout(logger as Test.Logger) as Boolean {
        resetCalibration();
        saveClass([[800.0, 0.0, [0, 0, 800, 0, 0]]]);
        var v = view(true);
        Application.Properties.setValue("Run1", 0.88);
        v.loadSettings();
        var ok = near(Settings.number("Run1"), 0.88);
        Application.Properties.setValue("StartWith", 0); // changed without telling the view
        v.onTimerStart();
        ok = ok && near(Settings.number("Run1"), 0.0) && near(v.stepLength(165), 1.1);
        ok = ok && expect(logger, v, "RUN 1", "0.00") && Calibration.measured(0) == null;
        resetCalibration();
        Application.Properties.setValue("StartWith", 1);
        return ok;
    }

    // The starting step length, for an average of 12 km/h.
    (:test)
    function strideModel(logger as Test.Logger) as Boolean {
        var own = Stride.typicalCadence(170.0, 12.0);
        var atOwn = Stride.length(168, own, 12.0);
        var faster = Stride.length(176, own, 12.0); // about 5% more cadence
        var silly = Stride.length(260, own, 12.0);  // a cadence glitch
        logger.debug("own " + own + " at own " + atOwn + " faster " + faster + " max " + silly);
        // 200 m a minute at 168 steps: 1.19 m.
        var ok = near(own, 168.0) && (atOwn - 1.19).abs() < 0.01;
        // 5% more cadence: about 10% longer steps.
        ok = ok && (faster / atOwn - 1.095).abs() < 0.01;
        ok = ok && (silly / atOwn - 1.4).abs() < 0.01;
        // Someone who takes more steps at the same speed takes shorter ones.
        ok = ok && near(Stride.length(180, 180.0, 12.0) * 180, atOwn * 168);
        ok = ok && (Stride.walkLength(170.0) - 0.697).abs() < 0.01;
        // A taller runner at the same speed: fewer, longer steps.
        return ok && Stride.typicalCadence(190.0, 12.0) < own;
    }
}
