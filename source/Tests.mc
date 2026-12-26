import Toybox.Activity;
import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// Round tracking, run with ./build.sh test. Distance and drawing need a real activity.
(:test)
module Tests {
    function split(type as Number) as Activity.SplitInfo {
        var s = new Activity.SplitInfo();
        s.splitType = type as SplitInfo.SplitType;
        return s;
    }

    function view(strengthFirst as Boolean) as HybridRoundsView {
        Application.Properties.setValue("StartWith", strengthFirst ? 1 : 0);
        Application.Properties.setValue("ShowEvents", false);
        return new HybridRoundsView(false);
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
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_ACTIVE)); // first round's own event
        ok = ok && expect(logger, v, "RUN 1", "0.00");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_REST));
        ok = ok && expect(logger, v, "REST · NEXT: STRENGTH 1", "0:00");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_ACTIVE));
        ok = ok && expect(logger, v, "STRENGTH 1", "0:00");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_REST));
        ok = ok && expect(logger, v, "REST · NEXT: RUN 2", "0:00");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_ACTIVE));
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
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_INTERVAL_ACTIVE));
        ok = ok && expect(logger, v, "STRENGTH 1", "0:00");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_INTERVAL_ACTIVE));
        ok = ok && expect(logger, v, "RUN 1", "0.00");
        v.onTimerReset();
        ok = ok && expect(logger, v, "START WITH", "Strength");
        return ok;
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
        Calibration.saveLastClass([[800, 165]] as Array<Array<Number>?>);
        var v = view(true);
        Application.Properties.setValue("Run1", 0.88);
        Application.Properties.setValue("StartWith", 0); // changed without telling the view
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_WORKOUT_ROUND));
        v.onTimerStart();
        var ok = expect(logger, v, "RUN 1", "0.00");
        ok = ok && near(Settings.number("Run1"), 0.0) && near(v.stepLength(165), 1.1);
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_WORKOUT_ROUND));
        ok = ok && expect(logger, v, "STRENGTH 1", "0:00");
        resetCalibration();
        return ok;
    }

    function near(a as Float, b as Float) as Boolean {
        return (a - b).abs() < 0.001;
    }

    function resetCalibration() as Void {
        Application.Storage.deleteValue("bandLengths");
        Application.Storage.deleteValue("bandCadences");
        Application.Storage.deleteValue("bandCounts");
        for (var i = 1; i <= 4; i++) {
            Application.Properties.setValue("Run" + i, 0.0);
        }
        Application.Storage.deleteValue("lastRuns");
    }

    // Step length at a cadence for 1.70 m, with the usual speed given.
    function step(cadence as Number, speedKmh as Float) as Float {
        return Calibration.stepLength(Calibration.lengths(), Calibration.cadences(), cadence,
            170.0, speedKmh);
    }

    // Cadence bands: under 150, 150s, 160s, 170s, 180 and over (steps per minute).
    // Assumes the simulator shows km (Settings > Units Display: metric).
    (:test)
    function calibrationPerRun(logger as Test.Logger) as Boolean {
        resetCalibration();
        Calibration.apply(1000.0);
        // Nothing learned: the starting estimate.
        var ok = near(step(165, 12.0), Stride.length(165, 170.0, 12.0));

        // Last class: Run 1 at 165 spm, 800 steps; Run 2 at 175 spm, 900 steps; Run 3 measured
        // by GPS (null); no Run 4.
        Calibration.saveLastClass([[800, 165], [900, 175], null] as Array<Array<Number>?>);
        Application.Properties.setValue("Run1", 0.88); // 1.10 m a step
        Application.Properties.setValue("Run2", 1.17); // 1.30 m a step
        Application.Properties.setValue("Run3", 1.0);  // GPS run: cleared, nothing learned
        Calibration.apply(1000.0);
        logger.debug("165: " + step(165, 12.0) + " 175: " + step(175, 12.0) + " 155: " + step(155, 12.0));
        ok = ok && near(step(165, 12.0), 1.1) && near(step(175, 12.0), 1.3);
        ok = ok && near(Application.Properties.getValue("Run1") as Float, 0.0);
        ok = ok && near(Application.Properties.getValue("Run3") as Float, 0.0);

        // Learned lengths don't change with the usual speed setting.
        ok = ok && near(step(165, 9.0), 1.1) && near(step(175, 15.0), 1.3);

        // A band with nothing learned (150s): the estimate there, scaled the way the nearest
        // learned band (160s, learned at 165 spm) differs from its estimate.
        var expected = Stride.length(155, 170.0, 12.0) * 1.1 / Stride.length(165, 170.0, 12.0);
        ok = ok && near(step(155, 12.0), expected);
        // Walking steps are never calibrated.
        ok = ok && near(step(110, 12.0), Stride.length(110, 170.0, 12.0));

        // Entering again without a new class changes nothing.
        Application.Properties.setValue("Run1", 0.4);
        Calibration.apply(1000.0);
        ok = ok && near(step(165, 12.0), 1.1);

        // Next class, Run 1 at 162 spm: 1000 steps, 1.2 km. The band averages 1.1 and 1.2.
        Calibration.saveLastClass([[1000, 162]] as Array<Array<Number>?>);
        Application.Properties.setValue("Run1", 1.2);
        Calibration.apply(1000.0);
        ok = ok && near(step(165, 12.0), 1.15);

        // A typo (0.12 for 1.2: 0.12 m a step) is ignored.
        Calibration.saveLastClass([[1000, 162]] as Array<Array<Number>?>);
        Application.Properties.setValue("Run1", 0.12);
        Calibration.apply(1000.0);
        ok = ok && near(step(165, 12.0), 1.15);

        // Reset clears what was learned.
        resetCalibration();
        Calibration.apply(1000.0);
        ok = ok && near(step(175, 12.0), Stride.length(175, 170.0, 12.0));
        return ok;
    }

    // The settings menu's numbers, and that an entry stays until the next workout starts.
    (:test)
    function settingsMenu(logger as Test.Logger) as Boolean {
        var ok = true;
        var kms = [0.0, 0.05, 1.0, 1.07, 1.29, 9.99, 12.34, 20.99] as Array<Float>;
        for (var i = 0; i < kms.size(); i++) {
            var d = Settings.toDigits("Run1", kms[i]);
            logger.debug(kms[i] + " " + d);
            ok = ok && d.size() == 3 && near(Settings.fromDigits(d), kms[i]);
        }
        for (var t = 30; t <= 309; t++) {
            var d = Settings.toDigits("UsualSpeed", t / 10.0);
            ok = ok && d[0] == t / 10 && d[1] == t % 10 && near(Settings.fromDigits(d), t / 10.0);
        }

        resetCalibration();
        Calibration.saveLastClass([[800, 165]] as Array<Array<Number>?>);
        var v = view(true);
        Application.Properties.setValue("Run1", 0.88);
        v.loadSettings();
        ok = ok && near(Settings.number("Run1"), 0.88);
        Application.Properties.setValue("StartWith", 0); // changed without telling the view
        v.onTimerStart();
        ok = ok && near(Settings.number("Run1"), 0.0) && near(v.stepLength(165), 1.1);
        ok = ok && expect(logger, v, "RUN 1", "0.00");

        new SettingsMenu(); // builds without errors
        // Entering 1.05 km from 0.00: up 1, next, next, down 5 (round past 0).
        var n = new NumberView("Run1", "Run 1");
        n.change(1);
        ok = ok && n.move(1) && n.move(1);
        for (var i = 0; i < 5; i++) {
            n.change(-1);
        }
        ok = ok && !n.move(1) && near(n.value(), 1.05);
        // The speed stays within 3 to 30.
        Application.Properties.setValue("UsualSpeed", 30.0);
        n = new NumberView("UsualSpeed", "Speed");
        n.change(1);
        ok = ok && near(n.value(), 3.0);
        n.change(-1);
        ok = ok && near(n.value(), 30.0);
        Application.Properties.setValue("UsualSpeed", 10.0);
        resetCalibration();
        Application.Properties.setValue("StartWith", 1);
        return ok;
    }

    // The starting step length for 1.70 m at a usual 12 km/h.
    (:test)
    function strideModel(logger as Test.Logger) as Boolean {
        var c0 = Stride.usualCadence(170.0, 12.0);
        var atUsual = Stride.length(168, 170.0, 12.0);
        var faster = Stride.length(176, 170.0, 12.0);  // about 5% more cadence
        var walking = Stride.length(110, 170.0, 12.0);
        var silly = Stride.length(260, 170.0, 12.0);    // a cadence glitch
        logger.debug("c0 " + c0 + " usual " + atUsual + " faster " + faster + " walk " + walking + " max " + silly);
        // 200 m a minute at 168 steps: 1.19 m.
        var ok = near(c0, 168.0) && (atUsual - 1.19).abs() < 0.01;
        // 5% more cadence: about 10% longer steps, 12% faster.
        ok = ok && (faster / atUsual - 1.095).abs() < 0.01;
        ok = ok && (walking - 0.697).abs() < 0.01;
        ok = ok && (silly / atUsual - 1.4).abs() < 0.01;
        // A taller runner at the same speed: fewer, longer steps.
        ok = ok && Stride.usualCadence(190.0, 12.0) < c0;
        return ok;
    }
}
