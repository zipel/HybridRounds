import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.FitContributor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.UserProfile;
import Toybox.WatchUi;

// A data field for Garmin's HIIT activity. It follows the rounds (Run, Rest, Strength, Rest,
// Run...), measures each run's distance, shows the number Garmin lacks for the current
// phase, and saves the run distances to the activity.
//
// Test build, 2026-12-20: the "Show test info" setting adds the lap and round events and the step
// length in use to the label line. First class: 2026-12-27.
class HybridRoundsView extends WatchUi.DataField {
    private const MAX_RUNS = 8;
    // A lap with no round event within this long moves the phase on by itself (milliseconds).
    private const LAP_WAIT_MS = 2000;

    // Settings
    private var _startWithStrength as Boolean = false;
    private var _showEvents as Boolean = true;

    // Rounds: _round counts active rounds started, 0 before the first.
    private var _round as Number = 0;
    private var _inRest as Boolean = false;
    private var _activeSplitThisRound as Boolean = false;
    // Activity timer when the current run, rest or strength started (milliseconds, without
    // pauses), and its time so far as shown (seconds, see updateClock).
    private var _phaseStartTimer as Number = 0;
    private var _shownSecs as Number = 0;
    private var _lapTimer as Number = 0; // activity timer at the last lap

    // Run distance, one entry per run started.
    private var _runs as Array<RunLog> = [] as Array<RunLog>;
    private var _runStartGps as Float = 0.0;
    private var _measuring as Boolean = false;
    private var _cadence as StepCadence = new StepCadence();
    private var _steps as Number = 0; // since the workout began, saved with every record
    private var _lastTimer as Number = 0; // activity timer at the last compute

    // For the step length (see Stride): the user's height, usual treadmill speed and typical
    // cadence, and their running steps and seconds in this workout.
    private var _heightCm as Float = 170.0;
    private var _usualKmh as Float = 10.0;
    private var _typicalCadence as Float = 160.0;
    private var _ranSteps as Number = 0;
    private var _ranSecs as Number = 0;

    // Learned step length per cadence band (see Calibration).
    private var _lengths as Array<Float> = [] as Array<Float>;
    private var _step as Float = 0.0; // the step length in use now, for the test info

    // Events, for the test info
    private var _laps as Number = 0;
    private var _splits as Number = 0;
    private var _lastSplitType as Number = -1;
    private var _lastSplitAt as Number? = null; // null: none yet
    private var _pendingLapAt as Number? = null;

    // Saved to the activity
    private var _fitTotal as FitContributor.Field?;
    private var _fitRuns as Array<FitContributor.Field> = [] as Array<FitContributor.Field>;
    private var _fitSteps as FitContributor.Field?;

    // saveToActivity is false in unit tests, where createField isn't available.
    function initialize(saveToActivity as Boolean) {
        DataField.initialize();
        loadSettings();
        if (!saveToActivity) {
            return;
        }

        _fitTotal = createField("run_total", 0, FitContributor.DATA_TYPE_FLOAT,
            {:mesgType => FitContributor.MESG_TYPE_SESSION, :units => "km"});
        for (var i = 0; i < MAX_RUNS; i++) {
            _fitRuns.add(createField("run_" + (i + 1), i + 1, FitContributor.DATA_TYPE_UINT16,
                {:mesgType => FitContributor.MESG_TYPE_SESSION, :units => "m"}));
        }
        // Test build: with the steps of every second, a class can be worked out again afterwards.
        _fitSteps = createField("steps", 13, FitContributor.DATA_TYPE_UINT16,
            {:mesgType => FitContributor.MESG_TYPE_RECORD, :units => "steps"});
    }

    function loadSettings() as Void {
        var start = Application.Properties.getValue("StartWith");
        _startWithStrength = (start instanceof Number) && start == 1;
        var show = Application.Properties.getValue("ShowEvents");
        _showEvents = !(show instanceof Boolean) || show;

        // Usual treadmill speed, in km/h or mph as the watch shows distance.
        var speed = Application.Properties.getValue("UsualSpeed");
        if ((speed instanceof Float || speed instanceof Number) && speed.toFloat() > 0.0) {
            _usualKmh = speed.toFloat() * (metric() ? 1.0 : 1.609344);
        }
        // Height from the Garmin profile, in centimetres.
        var height = UserProfile.getProfile().height;
        if (height != null && height >= 120 && height <= 230) {
            _heightCm = height.toFloat();
        }
        _typicalCadence = Stride.typicalCadence(_heightCm, _usualKmh);
        _lengths = Calibration.lengths();
    }

    // ---- Calibration ----

    // Metres per running step at this cadence: learned, or estimated from the usual speed.
    function stepLength(cadence as Number) as Float {
        return Calibration.stepLength(_lengths, cadence, ownCadence(), _usualKmh);
    }

    // The user's average running cadence in this workout. It starts from the typical one, which
    // counts as half a minute of running.
    private function ownCadence() as Float {
        return (_typicalCadence * 0.5 + _ranSteps) / (0.5 + _ranSecs / 60.0);
    }

    // Keeps this class's Runs 1-4 for calibration.
    private function saveLastClass() as Void {
        var runs = [] as Array<Array<Application.Storage.ValueType>?>;
        var any = false;
        for (var i = 0; i < Calibration.RUNS && i < _runs.size(); i++) {
            var log = _runs[i].toStorage();
            runs.add(log);
            any = any || log != null;
        }
        if (any) {
            Calibration.saveLastClass(runs);
        }
    }

    // ---- Rounds ----

    private function isRunRound(round as Number) as Boolean {
        // Round 1 is the chosen first kind, then they alternate.
        return round >= 1 && ((round % 2 == 1) != _startWithStrength);
    }

    private function runNumber(round as Number) as Number {
        // Run rounds are 1, 3, 5... (or 2, 4, 6... when starting with strength).
        return _startWithStrength ? round / 2 : (round + 1) / 2;
    }

    private function strengthNumber(round as Number) as Number {
        return _startWithStrength ? (round + 1) / 2 : round / 2;
    }

    // at: the activity timer when the round began.
    private function nextActiveRound(at as Number) as Void {
        if (_round == 0) {
            startWorkout();
            if (at < 2000) {
                at = 0; // the timer starts at 0, even if the event comes a little late
            }
        }
        _round += 1;
        _inRest = false;
        _activeSplitThisRound = false;
        _measuring = false;
        startPhaseClock(at);
        if (isRunRound(_round)) {
            _runs.add(new RunLog());
            _measuring = true;
            _runStartGps = gpsDistance(Activity.getActivityInfo());
        }
    }

    // The activity timer, milliseconds.
    private function timerNow() as Number {
        var info = Activity.getActivityInfo();
        return (info != null && info.timerTime != null) ? info.timerTime as Number : 0;
    }

    function startPhaseClock(at as Number) as Void {
        _phaseStartTimer = at;
        _shownSecs = 0;
    }

    // The phase's time from the activity timer. The watch redraws the field about once a second,
    // at any point within the timer's second (seen on a fenix 8, 2026-12-26: at 32.9, 38.2 and
    // 58.1 s). Cutting off the fraction would show 0:32 from 32.9 to 33.9, almost a second behind
    // Garmin's fields, so round to the nearest second: at most half a second off either way.
    function updateClock(timer as Number) as Void {
        if (_round > 0) {
            _shownSecs = (timer + 500) / 1000 - (_phaseStartTimer + 500) / 1000;
        }
    }

    // Read the timer again when drawing: the last compute can be up to a second old.
    (:nodemo)
    private function refreshClock() as Void {
        updateClock(timerNow());
    }

    (:demo)
    private function refreshClock() as Void {
    }

    // at: the activity timer when the rest began.
    private function startRest(at as Number) as Void {
        if (_round == 0) {
            return; // a rest before any round: nothing to end
        }
        _inRest = true;
        _measuring = false;
        startPhaseClock(at);
    }

    function onTimerStart() as Void {
        if (_round == 0) {
            nextActiveRound(timerNow());
        }
    }

    // A new workout, before its first round. HIIT on a fenix 8 sends the first round event before
    // onTimerStart (seen 2026-12-26), so this runs from whichever comes first.
    private function startWorkout() as Void {
        // The settings are read again in case the menu ran apart from this view.
        loadSettings();
        // Learn from the Run 1-4 distances entered since the last workout. Only now, so an entry
        // can still be seen and corrected in the settings until then.
        Calibration.apply(metric() ? 1000.0 : 1609.344, _typicalCadence, _usualKmh);
        _lengths = Calibration.lengths();
        _steps = 0;
        _ranSteps = 0;
        _ranSecs = 0;
    }

    function onTimerStop() as Void {
        saveLastClass();
    }

    function onTimerReset() as Void {
        saveLastClass();
        _round = 0;
        _inRest = false;
        _activeSplitThisRound = false;
        _runs = [] as Array<RunLog>;
        _measuring = false;
        _laps = 0;
        _splits = 0;
        _lastSplitType = -1;
        _lastSplitAt = null;
        _pendingLapAt = null;
    }

    function onTimerSplitStart(info as Activity.SplitInfo) as Void {
        _splits += 1;
        _pendingLapAt = null;
        _lastSplitAt = System.getTimer();
        var type = info.splitType;
        _lastSplitType = (type != null) ? type as Number : -1;

        if (type == SplitInfo.SPLIT_TYPE_INTERVAL_REST
            || type == SplitInfo.SPLIT_TYPE_INTERVAL_RECOVERY
            || type == SplitInfo.SPLIT_TYPE_RUN_REST
            || type == SplitInfo.SPLIT_TYPE_ROUND_REST) {
            startRest(timerNow());
        } else if (type == SplitInfo.SPLIT_TYPE_INTERVAL_ACTIVE
            || type == SplitInfo.SPLIT_TYPE_INTERVAL_OTHER
            || type == SplitInfo.SPLIT_TYPE_RUN_ACTIVE
            || type == SplitInfo.SPLIT_TYPE_WORKOUT_ROUND
            || type == SplitInfo.SPLIT_TYPE_ROUND_ACTIVE) {
            // The first active round event may come right after the timer started round 1.
            if (_round == 0 || _inRest || _activeSplitThisRound) {
                nextActiveRound(timerNow());
            }
            _activeSplitThisRound = true;
        }
    }

    function onTimerLap() as Void {
        _laps += 1;
        // If the watch sends a round event for this press, that one decides. Wait for it.
        // (System.getTimer() can be negative on a watch that has been on for weeks.)
        var split = _lastSplitAt;
        if (split == null || System.getTimer() - split > LAP_WAIT_MS) {
            _pendingLapAt = System.getTimer();
            _lapTimer = timerNow();
        }
    }

    // A lap that no round event explained: alternate round and rest.
    private function applyPendingLap() as Void {
        var at = _pendingLapAt;
        if (at == null || System.getTimer() - at < LAP_WAIT_MS) {
            return;
        }
        _pendingLapAt = null;
        if (_inRest || _round == 0) {
            nextActiveRound(timerNow());
        } else {
            startRest(_lapTimer); // the wait above counts as rest
        }
    }

    // ---- Distance ----

    private function gpsDistance(info as Activity.Info?) as Float {
        if (info != null && info.elapsedDistance != null) {
            return info.elapsedDistance as Float;
        }
        return 0.0;
    }

    function compute(info as Activity.Info) as Void {
        if (demo()) {
            return;
        }
        applyPendingLap();
        var timer = info.timerTime;
        if (timer == null) {
            return;
        }
        updateClock(timer);
        // compute also runs while the timer is stopped: then the timer hasn't moved.
        var steps = ActivityMonitor.getInfo().steps;
        if (steps != null) {
            measure(steps, gpsDistance(info), timer != _lastTimer);
        }
        _lastTimer = timer;
    }

    // One second of the workout: the watch's step count today, and the metres GPS has measured.
    function measure(stepCount as Number, gps as Float, timerRuns as Boolean) as Void {
        // Every second, also between runs and in a pause: a run then starts with a cadence, and
        // steps taken in a pause aren't added when it ends.
        var steps = _cadence.add(stepCount);
        if (_round == 0 || !timerRuns) {
            return;
        }
        _steps += steps;
        var fitSteps = _fitSteps;
        if (fitSteps != null) {
            fitSteps.setData(_steps > 65534 ? 65534 : _steps);
        }
        if (!_measuring || _runs.size() == 0) {
            return;
        }

        // The steps since the last second, times the step length for the current cadence.
        var run = _runs[_runs.size() - 1];
        var cadence = _cadence.perMinute();
        if (cadence < Stride.WALK_CADENCE) {
            _step = Stride.walkLength(_heightCm);
            run.addWalking(steps, _step);
        } else {
            _ranSteps += steps;
            _ranSecs += 1;
            _step = stepLength(cadence);
            run.addRunning(steps, _step, Calibration.band(cadence));
        }
        // GPS outdoors when HIIT has it on, steps otherwise: take whichever moved more.
        run.metres = run.stepMetres();
        run.gps = gps - _runStartGps > run.metres;
        if (run.gps) {
            run.metres = gps - _runStartGps;
        }
        saveToFit();
    }

    // ---- Demo build (./build.sh demo) ----
    // Steps through the phases with made-up distances, for the simulator, where no rounds
    // happen. It goes through the real round handlers; only the distance is faked.

    (:demo) private var _demoTick as Number = 0;

    (:nodemo)
    private function demo() as Boolean {
        return false;
    }

    (:demo)
    private function demo() as Boolean {
        var step = _demoTick / 5; // 5 s per phase
        var inStep = _demoTick % 5;
        _demoTick = (_demoTick + 1) % 40;
        if (inStep == 0) {
            _laps += step > 0 ? 1 : 0;
            if (step == 0) {
                onTimerReset();
            } else if (step == 1) {
                onTimerStart();
            } else if (step % 2 == 0) {
                fakeSplit(SplitInfo.SPLIT_TYPE_ROUND_REST);
            } else {
                fakeSplit(SplitInfo.SPLIT_TYPE_ROUND_ACTIVE);
            }
        }
        if (_measuring && _runs.size() > 0) {
            var run = _runs.size();
            // Run n reaches a little over 1 km by its last second.
            _runs[run - 1].metres = 600.0 + run * 100 + inStep * 120;
        } else if (_round > 0) {
            _shownSecs = (_inRest ? 40 : 185) + inStep;
        }
        return true;
    }

    (:demo)
    private function fakeSplit(type as Number) as Void {
        var s = new Activity.SplitInfo();
        s.splitType = type as SplitInfo.SplitType;
        onTimerSplitStart(s);
    }

    private function totalRun() as Float {
        var total = 0.0;
        for (var i = 0; i < _runs.size(); i++) {
            total += _runs[i].metres;
        }
        return total;
    }

    private function saveToFit() as Void {
        var total = _fitTotal;
        if (total != null) {
            total.setData(totalRun() / 1000.0);
        }
        var i = _runs.size() - 1;
        if (i < MAX_RUNS) {
            var metres = _runs[i].metres.toNumber();
            if (i < _fitRuns.size()) {
                _fitRuns[i].setData(metres > 65534 ? 65534 : metres);
            }
        }
    }

    // ---- Drawing ----

    function onUpdate(dc as Graphics.Dc) as Void {
        var bg = getBackgroundColor();
        var dark = bg == Graphics.COLOR_BLACK;
        var fg = dark ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        var dim = dark ? Graphics.COLOR_LT_GRAY : Graphics.COLOR_DK_GRAY;
        dc.setColor(fg, bg);
        dc.clear();

        refreshClock();
        var texts = phaseTexts();
        var label = texts[0] as String;
        var value = texts[1] as String;
        var unit = texts[2] as String?;

        var w = dc.getWidth();
        var h = dc.getHeight();
        var labelFont = Graphics.FONT_XTINY;
        // At the top of the screen (full screen, or the top field) the round edge cuts the
        // first line: start lower and keep it narrower.
        var top = (getObscurityFlags() & OBSCURE_TOP) != 0 ? (h * 0.1).toNumber() : 0;
        var labelW = top > 0 ? (w * 0.6).toNumber() : w;
        // In a narrow place, what comes next matters more than the word "REST".
        if (label.find("REST · ") == 0 && dc.getTextWidthInPixels(label, labelFont) > labelW) {
            label = label.substring(7, label.length()) as String;
        }
        if (_showEvents) {
            label += testInfo();
        }

        // Fonts carry empty space above the letters. Lay out by the letters themselves: capitals
        // and digits reach about 75-80% of a font's ascent above the baseline (fenix 8 fonts).
        var labelCap = (Graphics.getFontAscent(labelFont) * 0.75).toNumber();
        var gap = labelCap / 2;

        // The value: the largest font whose digits fit under the label.
        var unitFont = Graphics.FONT_SMALL;
        var unitW = unit != null ? dc.getTextWidthInPixels(" " + unit, unitFont) : 0;
        var fonts = unit != null || value.find(":") != null
            ? [Graphics.FONT_NUMBER_THAI_HOT, Graphics.FONT_NUMBER_HOT, Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD, Graphics.FONT_MEDIUM]
            : [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY];
        var room = h - top - labelCap - gap;
        var font = fonts[fonts.size() - 1];
        for (var i = 0; i < fonts.size(); i++) {
            var f = fonts[i];
            if (Graphics.getFontAscent(f) * 0.8 <= room && dc.getTextWidthInPixels(value, f) + unitW <= w * 0.85) {
                font = f;
                break;
            }
        }
        var valueH = (Graphics.getFontAscent(font) * 0.8).toNumber();

        // Label and value as one block, centred in the field.
        var blockTop = top + (h - top - labelCap - gap - valueH) / 2;
        var labelBase = blockTop + labelCap;
        var valueBase = labelBase + gap + valueH;

        dc.setColor(dim, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, labelBase - Graphics.getFontAscent(labelFont), labelFont,
            fitText(dc, label, labelFont, labelW), Graphics.TEXT_JUSTIFY_CENTER);

        var valueW = dc.getTextWidthInPixels(value, font);
        var x = (w - valueW - unitW) / 2;
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, valueBase - Graphics.getFontAscent(font), font, value, Graphics.TEXT_JUSTIFY_LEFT);
        if (unit != null) {
            // The unit sits on the number's baseline.
            dc.setColor(dim, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + valueW, valueBase - Graphics.getFontAscent(unitFont), unitFont, " " + unit,
                Graphics.TEXT_JUSTIFY_LEFT);
        }
    }

    // What the box shows now: [label, value, unit or null].
    function phaseTexts() as [String, String, String?] {
        var label;
        var value;
        var unit = null as String?;
        if (_round == 0) {
            label = "START WITH";
            value = _startWithStrength ? "Strength" : "Run";
        } else if (_inRest) {
            var next = _round + 1;
            label = "REST · NEXT: " + (isRunRound(next) ? "RUN " + runNumber(next)
                : "STRENGTH " + strengthNumber(next));
            value = timeText(_shownSecs);
        } else if (isRunRound(_round)) {
            var run = _runs.size() > 0 ? _runs[_runs.size() - 1].metres : 0.0;
            label = "RUN " + runNumber(_round);
            value = distanceText(run);
            unit = distanceUnit();
        } else {
            label = "STRENGTH " + strengthNumber(_round);
            value = timeText(_shownSecs);
        }
        return [label, value, unit];
    }

    // Added to the label by the "Show test info" setting.
    private function testInfo() as String {
        return " · L" + _laps + " S" + _splits + (_lastSplitType >= 0 ? " #" + _lastSplitType : "")
            + (_step > 0.0 ? " " + _step.format("%.2f") + "m" : "");
    }

    // Cuts text to the width, ending with "…".
    private function fitText(dc as Graphics.Dc, text as String, font as Graphics.FontType, width as Number) as String {
        if (dc.getTextWidthInPixels(text, font) <= width) {
            return text;
        }
        var s = text;
        while (s.length() > 1 && dc.getTextWidthInPixels(s + "…", font) > width) {
            s = s.substring(0, s.length() - 1) as String;
        }
        return s + "…";
    }

    private function metric() as Boolean {
        return System.getDeviceSettings().distanceUnits != System.UNIT_STATUTE;
    }

    private function distanceUnit() as String {
        return metric() ? "km" : "mi";
    }

    private function distanceText(metres as Float) as String {
        var d = metres / (metric() ? 1000.0 : 1609.344);
        return d.format("%.2f");
    }

    // Minutes and seconds, 0:00.
    private function timeText(secs as Number) as String {
        return (secs / 60).format("%d") + ":" + (secs % 60).format("%02d");
    }
}
