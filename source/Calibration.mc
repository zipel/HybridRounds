import Toybox.Application;
import Toybox.Lang;

// Step distance correction per pace, learned from the treadmill distances entered after class.
//
// The watch's step distance assumes a walking stride, so it is off by more the faster you run.
// The field keeps a correction factor per cadence band (steps per minute stands in for pace).
// After class, the user enters what the treadmill showed for Runs 1 to 4 in the settings. For
// each, the field compares it with its own uncorrected estimate for that run (kept in Storage)
// and updates the factor of the band of that run's cadence.
module Calibration {
    const RUNS = 4;
    // Band limits in steps per minute: under 150, 150-159, 160-169, 170-179, 180 and over.
    const LIMITS = [150, 160, 170, 180] as Array<Number>;
    const BANDS = 5;
    // Recent classes count most: a band's factor averages at most its last 5 entries.
    const MAX_WEIGHT = 4;

    function band(cadence as Number) as Number {
        var i = 0;
        while (i < LIMITS.size() && cadence >= LIMITS[i]) {
            i++;
        }
        return i;
    }

    // Factor per band, 0.0 where nothing has been learned yet.
    function factors() as Array<Float> {
        var f = Application.Storage.getValue("bandFactors");
        if (f instanceof Array && f.size() == BANDS) {
            return f as Array<Float>;
        }
        return [0.0, 0.0, 0.0, 0.0, 0.0] as Array<Float>;
    }

    function counts() as Array<Number> {
        var n = Application.Storage.getValue("bandCounts");
        if (n instanceof Array && n.size() == BANDS) {
            return n as Array<Number>;
        }
        return [0, 0, 0, 0, 0] as Array<Number>;
    }

    // The factor for a cadence: its band's, else the nearest band's that has one, else 1.
    function factorFor(f as Array<Float>, cadence as Number) as Float {
        var b = band(cadence);
        for (var d = 0; d < BANDS; d++) {
            if (b - d >= 0 && f[b - d] > 0.0) {
                return f[b - d];
            }
            if (b + d < BANDS && f[b + d] > 0.0) {
                return f[b + d];
            }
        }
        return 1.0;
    }

    // The last class's runs: [uncorrected metres, average cadence] each, null where unusable
    // (GPS measured it, or it was too short).
    function saveLastClass(runs as Array<Array<Numeric>?>) as Void {
        Application.Storage.setValue("lastRuns", runs as Array<Application.Storage.ValueType>);
    }

    // Uses whatever Run 1-4 distances were entered, then clears them. unitM: metres per km or mi.
    function apply(unitM as Float) as Void {
        var reset = Application.Properties.getValue("ResetCalibration");
        if (reset instanceof Boolean && reset) {
            Application.Storage.deleteValue("bandFactors");
            Application.Storage.deleteValue("bandCounts");
            Application.Properties.setValue("ResetCalibration", false);
        }
        var last = Application.Storage.getValue("lastRuns");
        if (!(last instanceof Array)) {
            return;
        }
        var f = factors();
        var n = counts();
        var changed = false;
        for (var i = 0; i < RUNS; i++) {
            var key = "Run" + (i + 1);
            var real = Application.Properties.getValue(key);
            var run = i < last.size() ? last[i] : null;
            if (!(real instanceof Float || real instanceof Number) || real.toFloat() <= 0.0) {
                continue;
            }
            // A run GPS measured (null) has nothing to correct: the entry is just cleared.
            if (run instanceof Array) {
                var raw = (run[0] as Numeric).toFloat();
                var cadence = (run[1] as Numeric).toNumber();
                var sample = raw > 0.0 ? real.toFloat() * unitM / raw : 0.0;
                // A typo (0.08 for 0.8) shouldn't wreck the factor.
                if (sample >= 0.5 && sample <= 2.5) {
                    var b = band(cadence);
                    var w = n[b] < MAX_WEIGHT ? n[b] : MAX_WEIGHT;
                    f[b] = (f[b] * w + sample) / (w + 1);
                    n[b] += 1;
                }
            }
            // Each run's estimate is used once.
            if (i < last.size()) {
                last[i] = null;
            }
            Application.Properties.setValue(key, 0.0);
            changed = true;
        }
        if (changed) {
            Application.Storage.setValue("bandFactors", f as Array<Application.Storage.ValueType>);
            Application.Storage.setValue("bandCounts", n as Array<Application.Storage.ValueType>);
            Application.Storage.setValue("lastRuns", last as Array<Application.Storage.ValueType>);
        }
    }
}
