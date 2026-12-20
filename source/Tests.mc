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
        ok = ok && expect(logger, v, "REST", "Strength 1");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_ACTIVE));
        ok = ok && expect(logger, v, "STRENGTH 1", "0.00");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_REST));
        ok = ok && expect(logger, v, "REST", "Run 2");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_ACTIVE));
        ok = ok && expect(logger, v, "RUN 2", "0.00");
        return ok;
    }

    (:test)
    function strengthFirstNoRests(logger as Test.Logger) as Boolean {
        var v = view(true);
        var ok = expect(logger, v, "START WITH", "Strength");
        v.onTimerStart();
        ok = ok && expect(logger, v, "STRENGTH 1", "0.00");
        // Back-to-back active rounds with no rest between them.
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_INTERVAL_ACTIVE));
        ok = ok && expect(logger, v, "STRENGTH 1", "0.00");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_INTERVAL_ACTIVE));
        ok = ok && expect(logger, v, "RUN 1", "0.00");
        v.onTimerReset();
        ok = ok && expect(logger, v, "START WITH", "Strength");
        return ok;
    }

    function near(a as Float, b as Float) as Boolean {
        return (a - b).abs() < 0.001;
    }

    function resetCalibration() as Void {
        Application.Properties.setValue("ResetCalibration", true);
        for (var i = 1; i <= 4; i++) {
            Application.Properties.setValue("Run" + i, 0.0);
        }
        Application.Storage.deleteValue("lastRuns");
    }

    // Cadence bands: under 150, 150s, 160s, 170s, 180 and over (steps per minute).
    // Assumes the simulator shows km (Settings > Units Display: metric).
    (:test)
    function calibrationPerRun(logger as Test.Logger) as Boolean {
        resetCalibration();
        var v = view(false);
        var ok = near(v.factorFor(165), 1.0);

        // Last class: Run 1 easy (155 spm, 800 m by steps), Run 2 fast (175 spm, 900 m),
        // Run 3 measured by GPS (null), no Run 4.
        Calibration.saveLastClass([[800.0, 155], [900.0, 175], null] as Array<Array<Numeric>?>);
        Application.Properties.setValue("Run1", 0.88); // x1.10
        Application.Properties.setValue("Run2", 1.17); // x1.30
        Application.Properties.setValue("Run3", 1.0);  // GPS run: ignored
        v.calibrate();
        logger.debug("155: " + v.factorFor(155) + " 175: " + v.factorFor(175) + " 165: " + v.factorFor(165));
        ok = ok && near(v.factorFor(155), 1.1) && near(v.factorFor(175), 1.3);
        // Bands with nothing learned borrow the nearest: 140 from 150s, 190 from 170s.
        ok = ok && near(v.factorFor(140), 1.1) && near(v.factorFor(190), 1.3);
        // Entered values are cleared, each once.
        ok = ok && near(Application.Properties.getValue("Run1") as Float, 0.0);
        ok = ok && near(Application.Properties.getValue("Run3") as Float, 0.0);

        // Entering again without a new class changes nothing.
        Application.Properties.setValue("Run1", 0.4);
        v.calibrate();
        ok = ok && near(v.factorFor(155), 1.1);

        // Next class, Run 1 again at 155 spm: 1000 m by steps, 1.2 on the treadmill. The band
        // averages 1.1 and 1.2.
        Calibration.saveLastClass([[1000.0, 158]] as Array<Array<Numeric>?>);
        Application.Properties.setValue("Run1", 1.2);
        v.calibrate();
        ok = ok && near(v.factorFor(155), 1.15);

        // A typo (0.12 for 1.2) is ignored.
        Calibration.saveLastClass([[1000.0, 158]] as Array<Array<Numeric>?>);
        Application.Properties.setValue("Run1", 0.12);
        v.calibrate();
        ok = ok && near(v.factorFor(155), 1.15);

        // A new view (next class) starts with the saved factors; reset clears them.
        ok = ok && near(view(false).factorFor(175), 1.3);
        resetCalibration();
        v.calibrate();
        ok = ok && near(v.factorFor(175), 1.0);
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
