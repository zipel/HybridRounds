import Toybox.Application;
import Toybox.Lang;

// One run as the field measured it.
class RunLog {
    var metres as Float = 0.0; // the distance shown and saved
    var gps as Boolean = false; // GPS measured it, not steps
    var millis as Number = 0;   // its time, without pauses
    private var _walked as Float = 0.0; // metres of walking steps
    private var _ran as Float = 0.0;    // metres of running steps
    private var _steps as Array<Number> = [0, 0, 0, 0, 0] as Array<Number>; // running, per cadence band

    function addWalking(steps as Number, length as Float) as Void {
        _walked += steps * length;
    }

    function addRunning(steps as Number, length as Float, band as Number) as Void {
        _steps[band] += steps;
        _ran += steps * length;
    }

    // Distance from steps.
    function stepMetres() as Float {
        return _walked + _ran;
    }

    // For Storage, as Calibration reads it: [metres, walked metres, running steps per band].
    // [metres] if GPS measured the run, null if it's too short to say anything.
    function toStorage() as Array<Application.Storage.ValueType>? {
        if (gps) {
            return [metres] as Array<Application.Storage.ValueType>;
        }
        return Calibration.sum(_steps) < Calibration.MIN_STEPS ? null
            : [metres, _walked, _steps] as Array<Application.Storage.ValueType>;
    }
}

// The user's real running step length per pace, learned from treadmill distances entered after
// class (2026-12-21; reworked after the first class, 2026-12-27).
//
// Cadence (steps per minute) stands in for pace, in five bands. During or after class the user
// enters what the treadmill showed for Runs 1 to 4. The field kept each run's steps per band
// (Storage "lastRuns"), so the step lengths so far can be stretched, all by the same share, until
// that run's steps add up to the treadmill's distance. They are kept as lengths, not factors, so
// changing the treadmill speed setting later leaves them as they are.
// Why bands: docs/distance-model.md.
module Calibration {
    const RUNS = 4;
    // The settings for what the treadmill showed.
    const KEYS = ["Run1", "Run2", "Run3", "Run4"] as Array<String>;
    // Band limits in steps per minute: under 150, 150-159, 160-169, 170-179, 180 and over.
    const LIMITS = [150, 160, 170, 180] as Array<Number>;
    const MIDDLES = [145, 155, 165, 175, 185] as Array<Number>;
    const BANDS = 5;
    // Fewer steps than this in a run, or in one of its bands, say nothing.
    const MIN_STEPS = 50;
    // Recent classes count most: a band averages at most its last 5 entries.
    const MAX_WEIGHT = 4;
    // An average running step outside this (metres) is a typo or a miscount, and is ignored.
    const MIN_STEP = 0.4;
    const MAX_STEP = 2.0;

    function band(cadence as Number) as Number {
        var i = 0;
        while (i < LIMITS.size() && cadence >= LIMITS[i]) {
            i++;
        }
        return i;
    }

    function sum(values as Array<Number>) as Number {
        var total = 0;
        for (var i = 0; i < values.size(); i++) {
            total += values[i];
        }
        return total;
    }

    function load(key as String, empty as Array<Numeric>) as Array<Numeric> {
        var a = Application.Storage.getValue(key);
        return (a instanceof Array && a.size() == BANDS) ? a as Array<Numeric> : empty;
    }

    // Per band: learned metres per step (0 = nothing learned), and how many runs it came from.
    function lengths() as Array<Float> {
        return load("bandLengths", [0.0, 0.0, 0.0, 0.0, 0.0] as Array<Numeric>) as Array<Float>;
    }

    function counts() as Array<Number> {
        return load("bandCounts", [0, 0, 0, 0, 0] as Array<Numeric>) as Array<Number>;
    }

    // The last class's Runs 1-4, as RunLog.toStorage gives them.
    function saveLastClass(runs as Array<Array<Application.Storage.ValueType>?>) as Void {
        Application.Storage.setValue("lastRuns", runs as Array<Application.Storage.ValueType>);
    }

    // What the field measured for a run of the last class (0 is Run 1), in metres, or null.
    function measured(run as Number) as Float? {
        var last = Application.Storage.getValue("lastRuns");
        if (last instanceof Array && run < last.size()) {
            var log = last[run];
            if (log instanceof Array && log.size() != 2) { // 2: from before 2026-12-27, see apply
                return (log[0] as Numeric).toFloat();
            }
        }
        return null;
    }

    // The step lengths, and how many runs each came from, once the distances entered for these runs
    // are learned too. runs: as RunLog.toStorage gives them. unitM: metres per km or mi.
    // typicalCadence and speedKmh: for the step length of bands with nothing learned yet (Stride).
    function learned(runs as Array<Application.Storage.ValueType>, unitM as Float, typicalCadence as Float,
        speedKmh as Float) as [Array<Float>, Array<Number>] {
        var len = lengths();
        var n = counts();
        var oldMetres = 0.0;
        var oldSteps = 0;
        for (var i = 0; i < RUNS && i < runs.size(); i++) {
            var metres = Settings.number(KEYS[i]) * unitM;
            var log = runs[i];
            if (metres <= 0.0 || !(log instanceof Array)) {
                continue;
            }
            if (log.size() == 3) {
                learn(len, n, metres - (log[1] as Numeric).toFloat(), log[2] as Array<Number>, typicalCadence, speedKmh);
            } else if (log.size() == 2) {
                oldMetres += metres;
                oldSteps += log[0] as Number;
            }
        }
        // Runs saved before 2026-12-27 hold only [steps, average cadence], and that average took in
        // standing time, so their pace isn't known. Their average step serves for every band until
        // a class says more (the band's count stays 0). Can go once the owner's watch has used them.
        if (plausible(oldMetres, oldSteps)) {
            for (var b = 0; b < BANDS; b++) {
                if (n[b] == 0) {
                    len[b] = oldMetres / oldSteps;
                }
            }
        }
        return [len, n];
    }

    // Learns from the distances entered for the last class for good, then clears them, also those
    // with no run to go with.
    function apply(unitM as Float, typicalCadence as Float, speedKmh as Float) as Void {
        var entered = false;
        for (var i = 0; i < RUNS; i++) {
            entered = entered || Settings.number(KEYS[i]) > 0.0;
        }
        if (!entered) {
            return;
        }
        var stored = Application.Storage.getValue("lastRuns");
        var last = (stored instanceof Array) ? stored : [] as Array<Application.Storage.ValueType>;
        var result = learned(last, unitM, typicalCadence, speedKmh);
        for (var i = 0; i < RUNS; i++) {
            if (Settings.number(KEYS[i]) > 0.0) {
                if (i < last.size()) {
                    last[i] = null; // each run is used once
                }
                Application.Properties.setValue(KEYS[i], 0.0);
            }
        }
        Application.Storage.setValue("bandLengths", result[0] as Array<Application.Storage.ValueType>);
        Application.Storage.setValue("bandCounts", result[1] as Array<Application.Storage.ValueType>);
        Application.Storage.setValue("lastRuns", last as Array<Application.Storage.ValueType>);
    }

    function plausible(metres as Float, steps as Number) as Boolean {
        return steps >= MIN_STEPS && metres >= MIN_STEP * steps && metres <= MAX_STEP * steps;
    }

    // One run: metres is the treadmill's distance without the walking steps. The length of each
    // band the run was in changes by the same share, so that its running steps add up to it.
    function learn(len as Array<Float>, n as Array<Number>, metres as Float, steps as Array<Number>,
        typicalCadence as Float, speedKmh as Float) as Void {
        if (!plausible(metres, sum(steps))) {
            return;
        }
        var before = [] as Array<Float>;
        var estimate = 0.0;
        for (var b = 0; b < BANDS; b++) {
            before.add(stepLength(len, MIDDLES[b], typicalCadence, speedKmh));
            estimate += steps[b] * before[b];
        }
        for (var b = 0; b < BANDS; b++) {
            if (steps[b] >= MIN_STEPS) {
                var w = n[b] < MAX_WEIGHT ? n[b] : MAX_WEIGHT;
                len[b] = (len[b] * w + before[b] * metres / estimate) / (w + 1);
                n[b] += 1;
            }
        }
    }

    // Metres per running step at this cadence: the learned length for its band; for a band with
    // nothing learned, the starting estimate (Stride) scaled the way the nearest learned band
    // differs from it; with nothing learned at all, the starting estimate.
    // ownCadence: the user's average cadence at speedKmh.
    function stepLength(len as Array<Float>, cadence as Number, ownCadence as Float, speedKmh as Float) as Float {
        var b = band(cadence);
        if (len[b] > 0.0) {
            return len[b];
        }
        var estimate = Stride.length(cadence, ownCadence, speedKmh);
        for (var d = 1; d < BANDS; d++) {
            var near = (b - d >= 0 && len[b - d] > 0.0) ? b - d
                : ((b + d < BANDS && len[b + d] > 0.0) ? b + d : -1);
            if (near >= 0) {
                return estimate * len[near] / Stride.length(MIDDLES[near], ownCadence, speedKmh);
            }
        }
        return estimate;
    }
}
