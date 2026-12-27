import Toybox.Lang;
import Toybox.Math;

// Step length before any calibration (2026-12-21; reworked after the first class, 2026-12-27).
//
// The user gives their average treadmill speed. At their own average cadence, one step is then
// speed / cadence: 10 km/h at 160 steps a minute is 1.04 m. So an uncalibrated run comes out near
// that speed x the time spent running, whatever the user's cadence is. Faster running means
// longer and slightly quicker steps: as a rule of thumb, each 1% more cadence comes with about 2%
// longer steps. Below 130 a minute the steps count as walking, about 0.41 x height.
// These are general figures; the after-class calibration (Calibration) replaces them per pace.
module Stride {
    const REF_HEIGHT_CM = 170.0;
    const REF_SPEED_KMH = 12.0;
    const REF_CADENCE = 168.0;
    const LENGTH_PER_CADENCE = 2.0;
    const WALK_CADENCE = 130;

    // Typical cadence at this speed for this height, until the user's own is known: about 168 at
    // 12 km/h for 1.70 m, fewer for taller runners, a little higher at higher speeds.
    function typicalCadence(heightCm as Float, speedKmh as Float) as Float {
        var c = REF_CADENCE * Math.sqrt(REF_HEIGHT_CM / heightCm)
            * Math.pow(speedKmh / REF_SPEED_KMH, 0.3);
        return c < 140.0 ? 140.0 : (c > 195.0 ? 195.0 : c.toFloat());
    }

    // Metres per running step at this cadence, for someone who averages ownCadence at speedKmh.
    function length(cadence as Number, ownCadence as Float, speedKmh as Float) as Float {
        var usual = speedKmh * 1000.0 / 60.0 / ownCadence;
        var l = usual * (1.0 + LENGTH_PER_CADENCE * (cadence / ownCadence - 1.0));
        // Keep a noisy cadence from giving silly steps.
        return l < 0.6 * usual ? 0.6 * usual : (l > 1.4 * usual ? 1.4 * usual : l);
    }

    // Metres per walking step.
    function walkLength(heightCm as Float) as Float {
        return 0.0041 * heightCm;
    }
}

// Cadence (steps a minute) from the watch's step count over the last 10 seconds. HIIT gives no live
// cadence, but its step count changes almost every second (first class, 2026-12-27:
// docs/cadence-and-steps.md). The run's average, used until then, stayed low for minutes after any
// standing time, so running counted as walking.
class StepCadence {
    private const SECS = 10;
    private var _counts as Array<Number> = [] as Array<Number>; // one a second, oldest first

    // Adds this second's step count. Returns the steps taken since the second before.
    function add(count as Number) as Number {
        var size = _counts.size();
        if (size > 0 && count < _counts[size - 1]) {
            reset(); // the watch's count starts again at midnight
            size = 0;
        }
        var steps = size > 0 ? count - _counts[size - 1] : 0;
        _counts.add(count);
        if (size > SECS) {
            _counts = _counts.slice(1, null);
        }
        return steps;
    }

    function perMinute() as Number {
        var secs = _counts.size() - 1;
        return secs > 0 ? (_counts[secs] - _counts[0]) * 60 / secs : 0;
    }

    function reset() as Void {
        _counts = [] as Array<Number>;
    }
}
