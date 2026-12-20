import Toybox.Lang;
import Toybox.Math;

// Running step length from cadence, before any calibration (2026-12-21).
//
// Starting point: the user's usual average treadmill speed and their height. At that speed a
// runner of 1.70 m typically takes about 168 steps per minute (taller runners fewer, shorter
// more), so one step there is speed / that cadence: 12 km/h at 168 spm is 1.19 m. Faster running
// means longer and slightly quicker steps: as a rule of thumb, each 1% more cadence comes with
// about 2% longer steps. Below 130 spm the steps count as walking, about 0.41 x height.
// These are general figures, not measurements of the user; the after-class calibration
// (Calibration) corrects them per pace.
module Stride {
    const REF_HEIGHT_CM = 170.0;
    const REF_SPEED_KMH = 12.0;
    const REF_CADENCE = 168.0;
    const LENGTH_PER_CADENCE = 2.0;
    const WALK_CADENCE = 130;

    // Typical cadence at the usual speed for this height: a little higher at higher speeds.
    function usualCadence(heightCm as Float, speedKmh as Float) as Float {
        var c = REF_CADENCE * Math.sqrt(REF_HEIGHT_CM / heightCm)
            * Math.pow(speedKmh / REF_SPEED_KMH, 0.3);
        return c < 140.0 ? 140.0 : (c > 195.0 ? 195.0 : c.toFloat());
    }

    // Metres per step at this cadence.
    function length(cadence as Number, heightCm as Float, speedKmh as Float) as Float {
        if (cadence < WALK_CADENCE) {
            return 0.0041 * heightCm;
        }
        var c0 = usualCadence(heightCm, speedKmh);
        var l0 = speedKmh * 1000.0 / 60.0 / c0;
        var l = l0 * (1.0 + LENGTH_PER_CADENCE * (cadence / c0 - 1.0));
        // Keep a noisy cadence from giving silly steps.
        return l < 0.6 * l0 ? 0.6 * l0 : (l > 1.4 * l0 ? 1.4 * l0 : l);
    }
}
