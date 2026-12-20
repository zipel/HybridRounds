import Toybox.Application;
import Toybox.Lang;

// The user's real running step length per pace, learned from treadmill distances entered after
// class (2026-12-21).
//
// Cadence (steps per minute) stands in for pace, in five bands. After class the user enters what
// the treadmill showed for Runs 1 to 4. The field kept each run's step count and average cadence
// (Storage "lastRuns"), so each entry gives a measured step length: distance / steps. That goes
// into the band of the run's cadence. Learned lengths don't depend on the starting estimate
// (Stride), so changing the usual speed setting later leaves them as they are.
module Calibration {
    const RUNS = 4;
    // Band limits in steps per minute: under 150, 150-159, 160-169, 170-179, 180 and over.
    const LIMITS = [150, 160, 170, 180] as Array<Number>;
    const BANDS = 5;
    // Recent classes count most: a band averages at most its last 5 entries.
    const MAX_WEIGHT = 4;
    // A measured step outside this (metres) is a typo or a miscount, and is ignored.
    const MIN_STEP = 0.4;
    const MAX_STEP = 2.0;

    function band(cadence as Number) as Number {
        var i = 0;
        while (i < LIMITS.size() && cadence >= LIMITS[i]) {
            i++;
        }
        return i;
    }

    function load(key as String, empty as Array<Numeric>) as Array<Numeric> {
        var a = Application.Storage.getValue(key);
        return (a instanceof Array && a.size() == BANDS) ? a as Array<Numeric> : empty;
    }

    // Per band: learned metres per step (0 = nothing learned), the average cadence of the runs
    // it was learned from, and how many entries.
    function lengths() as Array<Float> {
        return load("bandLengths", [0.0, 0.0, 0.0, 0.0, 0.0] as Array<Numeric>) as Array<Float>;
    }

    function cadences() as Array<Float> {
        return load("bandCadences", [0.0, 0.0, 0.0, 0.0, 0.0] as Array<Numeric>) as Array<Float>;
    }

    function counts() as Array<Number> {
        return load("bandCounts", [0, 0, 0, 0, 0] as Array<Numeric>) as Array<Number>;
    }

    // The last class's runs: [steps, average cadence] each, null where unusable (GPS measured
    // it, or it was too short).
    function saveLastClass(runs as Array<Array<Number>?>) as Void {
        Application.Storage.setValue("lastRuns", runs as Array<Application.Storage.ValueType>);
    }

    // Uses whatever Run 1-4 distances were entered, then clears them. unitM: metres per km or mi.
    function apply(unitM as Float) as Void {
        var reset = Application.Properties.getValue("ResetCalibration");
        if (reset instanceof Boolean && reset) {
            Application.Storage.deleteValue("bandLengths");
            Application.Storage.deleteValue("bandCadences");
            Application.Storage.deleteValue("bandCounts");
            Application.Properties.setValue("ResetCalibration", false);
        }
        var last = Application.Storage.getValue("lastRuns");
        if (!(last instanceof Array)) {
            return;
        }
        var len = lengths();
        var cad = cadences();
        var n = counts();
        var changed = false;
        for (var i = 0; i < RUNS; i++) {
            var key = "Run" + (i + 1);
            var real = Application.Properties.getValue(key);
            if (!(real instanceof Float || real instanceof Number) || real.toFloat() <= 0.0) {
                continue;
            }
            // A run GPS measured (null) has nothing to learn from: the entry is just cleared.
            var run = i < last.size() ? last[i] : null;
            if (run instanceof Array) {
                var steps = (run[0] as Numeric).toFloat();
                var cadence = (run[1] as Numeric).toFloat();
                var step = steps > 0.0 ? real.toFloat() * unitM / steps : 0.0;
                if (step >= MIN_STEP && step <= MAX_STEP) {
                    var b = band(cadence.toNumber());
                    var w = n[b] < MAX_WEIGHT ? n[b] : MAX_WEIGHT;
                    len[b] = (len[b] * w + step) / (w + 1);
                    cad[b] = (cad[b] * w + cadence) / (w + 1);
                    n[b] += 1;
                }
                last[i] = null;
            }
            // Each run is used once.
            Application.Properties.setValue(key, 0.0);
            changed = true;
        }
        if (changed) {
            Application.Storage.setValue("bandLengths", len as Array<Application.Storage.ValueType>);
            Application.Storage.setValue("bandCadences", cad as Array<Application.Storage.ValueType>);
            Application.Storage.setValue("bandCounts", n as Array<Application.Storage.ValueType>);
            Application.Storage.setValue("lastRuns", last as Array<Application.Storage.ValueType>);
        }
    }

    // Metres per step at this cadence: the learned length for its band; for a band with nothing
    // learned, the starting estimate scaled the way the nearest learned band differs from it;
    // with nothing learned at all, the starting estimate.
    function stepLength(len as Array<Float>, cad as Array<Float>, cadence as Number,
        heightCm as Float, speedKmh as Float) as Float {
        var estimate = Stride.length(cadence, heightCm, speedKmh);
        if (cadence < Stride.WALK_CADENCE) {
            return estimate;
        }
        var b = band(cadence);
        if (len[b] > 0.0) {
            return len[b];
        }
        for (var d = 1; d < BANDS; d++) {
            var near = (b - d >= 0 && len[b - d] > 0.0) ? b - d
                : ((b + d < BANDS && len[b + d] > 0.0) ? b + d : -1);
            if (near >= 0) {
                var there = Stride.length(cad[near].toNumber(), heightCm, speedKmh);
                return there > 0.0 ? estimate * len[near] / there : estimate;
            }
        }
        return estimate;
    }
}
