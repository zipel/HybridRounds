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
class HybridRoundsView extends WatchUi.DataField {
    // Runs saved one by one, with distance and pace. A data field gets 32 bytes in the activity's
    // summary: 2 for the total, and 2 + 5 for each of these. Later runs count only in the total.
    private const SAVED_RUNS = 4;
    private const PACE_SIZE = 5; // "5:36" and the byte that ends a text
    // How long a Lap press and a round event can lie apart and still belong together (milliseconds).
    private const LAP_WAIT_MS = 2000;

    // Settings
    private var _startWithStrength as Boolean = false;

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
    private var _stopped as Boolean = false;
    // What the treadmill showed for Runs 1-4, entered before the workout is saved: metres, 0 for not
    // entered (see readEntries).
    private var _entered as Array<Float> = [0.0, 0.0, 0.0, 0.0] as Array<Float>;

    // For the step length (see Stride): the user's height, usual treadmill speed and typical
    // cadence, and their running steps and seconds in this workout.
    private var _heightCm as Float = 170.0;
    private var _usualKmh as Float = 10.0;
    private var _typicalCadence as Float = 160.0;
    private var _ranSteps as Number = 0;
    private var _ranSecs as Number = 0;

    // Learned step length per cadence band (see Calibration).
    private var _lengths as Array<Float> = [] as Array<Float>;

    // Round events and Lap presses. Watches before API 5.2.2 have no round events: there every Lap
    // press moves on, as in HIIT itself. Unit tests set this too.
    var roundEvents as Boolean = Activity has :SplitInfo;
    private var _lastSplitAt as Number? = null; // null: none yet
    private var _pendingLapAt as Number? = null;

    // Saved to the activity
    private var _fitTotal as FitContributor.Field?;
    private var _fitRuns as Array<FitContributor.Field> = [] as Array<FitContributor.Field>;
    private var _fitPaces as Array<FitContributor.Field> = [] as Array<FitContributor.Field>;
    private var _fitSteps as FitContributor.Field?;

    // saveToActivity is false in unit tests, where createField isn't available.
    function initialize(saveToActivity as Boolean) {
        DataField.initialize();
        loadSettings();
        if (!saveToActivity) {
            return;
        }

        // Whole metres: Garmin Connect on iPhone has rounded a value in km (docs/data-field-limits.md).
        _fitTotal = createField("run_total", 14, FitContributor.DATA_TYPE_UINT16,
            {:mesgType => FitContributor.MESG_TYPE_SESSION, :units => "m"});
        for (var i = 0; i < SAVED_RUNS; i++) {
            _fitRuns.add(createField("run_" + (i + 1), i + 1, FitContributor.DATA_TYPE_UINT16,
                {:mesgType => FitContributor.MESG_TYPE_SESSION, :units => "m"}));
            // As text, 5:36: Garmin Connect on iPhone has rounded decimals to whole numbers.
            _fitPaces.add(createField("pace_" + (i + 1), i + 15, FitContributor.DATA_TYPE_STRING,
                {:mesgType => FitContributor.MESG_TYPE_SESSION, :units => "min/km", :count => PACE_SIZE}));
        }
        // With the steps in every record, a class can be worked out again afterwards.
        _fitSteps = createField("steps", 13, FitContributor.DATA_TYPE_UINT16,
            {:mesgType => FitContributor.MESG_TYPE_RECORD, :units => "steps"});
    }

    function loadSettings() as Void {
        var start = Application.Properties.getValue("StartWith");
        _startWithStrength = (start instanceof Number) && start == 1;

        // Usual treadmill speed, in km/h or mph as the watch shows distance.
        var speed = Settings.number("UsualSpeed");
        if (speed > 0.0) {
            _usualKmh = speed * Settings.unitMetres() / 1000.0;
        }
        // Height from the Garmin profile, in centimetres.
        var height = UserProfile.getProfile().height;
        if (height != null && height >= 120 && height <= 230) {
            _heightCm = height.toFloat();
        }
        _typicalCadence = Stride.typicalCadence(_heightCm, _usualKmh);
        loadLengths();
        readEntries();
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

    // The first runs of this workout, as Calibration takes them.
    private function logs(count as Number) as Array<Array<Application.Storage.ValueType>?> {
        var runs = [] as Array<Array<Application.Storage.ValueType>?>;
        for (var i = 0; i < Calibration.RUNS && i < count; i++) {
            runs.add(_runs[i].toStorage());
        }
        return runs;
    }

    // Keeps this workout's Runs 1-4 for calibration and for the settings, which show them.
    private function saveLastClass() as Void {
        var runs = logs(_runs.size());
        for (var i = 0; i < runs.size(); i++) {
            if (runs[i] != null) {
                Calibration.saveLastClass(runs);
                return;
            }
        }
    }

    // Distances entered for the last class: learn from them and clear them.
    private function learnFromLastClass() as Void {
        Calibration.apply(Settings.unitMetres(), _typicalCadence, _usualKmh);
        loadLengths();
    }

    // The learned step lengths, with what the distances entered for this workout's runs teach.
    private function loadLengths() as Void {
        _lengths = Calibration.learned(logs(runsOver()) as Array<Application.Storage.ValueType>,
            Settings.unitMetres(), _typicalCadence, _usualKmh)[0];
    }

    // How many of this workout's runs are over.
    private function runsOver() as Number {
        return _measuring && !_stopped ? _runs.size() - 1 : _runs.size();
    }

    // Distances entered for this workout's runs before it's saved, on the watch or the phone: they go
    // into the activity instead of the measured ones, so that Garmin Connect shows what the treadmill
    // showed. Nothing can change them once it's saved. The runs still to come are measured with what
    // they teach. Looked up every second, as the watch may not announce a change.
    function readEntries() as Void {
        if (_round == 0) {
            return;
        }
        var over = runsOver(); // the treadmill's distance isn't known before
        var changed = false;
        for (var i = 0; i < Calibration.RUNS; i++) {
            var metres = i < over ? Settings.number(Calibration.KEYS[i]) * Settings.unitMetres() : 0.0;
            if (metres != _entered[i]) {
                _entered[i] = metres;
                changed = true;
            }
        }
        if (changed) {
            loadLengths();
            saveToFit();
        }
    }

    // A run's distance: the one entered, or else the one measured.
    function runMetres(i as Number) as Float {
        return i < _entered.size() && _entered[i] > 0.0 ? _entered[i] : _runs[i].metres;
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
        endRun(at);
        _round += 1;
        _inRest = false;
        _activeSplitThisRound = false;
        startPhaseClock(at);
        if (isRunRound(_round)) {
            // An entry made before a run can't be about it: before the first run it's about the
            // last class, before a later one it's a mistake.
            var i = _runs.size();
            if (i == 0) {
                learnFromLastClass();
            } else if (i < Calibration.RUNS && Settings.number(Calibration.KEYS[i]) > 0.0) {
                Application.Properties.setValue(Calibration.KEYS[i], 0.0);
            }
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
        if (_round == 0 || _inRest) {
            return; // nothing to end, or the Lap press has shown this rest already
        }
        endRun(at);
        _inRest = true;
        startPhaseClock(at);
    }

    private function endRun(at as Number) as Void {
        if (_measuring) {
            _measuring = false;
            _runs[_runs.size() - 1].millis = at - _phaseStartTimer;
            saveToFit();
            saveLastClass();
        }
    }

    function onTimerStart() as Void {
        _stopped = false;
        if (_round == 0) {
            nextActiveRound(timerNow());
        }
    }

    // A new workout, before its first round. HIIT on a fenix 8 sends the first round event before
    // onTimerStart (seen 2026-12-26), so this runs from whichever comes first.
    private function startWorkout() as Void {
        // The settings are read again in case the menu ran apart from this view.
        loadSettings();
        // Only now, so an entry can still be seen and corrected in the settings until then.
        learnFromLastClass();
        _steps = 0;
        _ranSteps = 0;
        _ranSecs = 0;
    }

    function onTimerStop() as Void {
        _stopped = true;
        saveLastClass();
    }

    function onTimerReset() as Void {
        saveLastClass();
        _round = 0;
        _inRest = false;
        _activeSplitThisRound = false;
        _runs = [] as Array<RunLog>;
        _measuring = false;
        _stopped = false;
        _entered = [0.0, 0.0, 0.0, 0.0] as Array<Float>;
        _lastSplitAt = null;
        _pendingLapAt = null;
    }

    // Not type checked: watches before API 5.2.2 don't have SplitInfo, and never call this.
    (:typecheck(false))
    function onTimerSplitStart(info as Activity.SplitInfo) as Void {
        var type = info.splitType;
        if (type == SplitInfo.SPLIT_TYPE_INTERVAL_REST
            || type == SplitInfo.SPLIT_TYPE_INTERVAL_RECOVERY
            || type == SplitInfo.SPLIT_TYPE_RUN_REST
            || type == SplitInfo.SPLIT_TYPE_ROUND_REST) {
            onRoundEvent(true);
        } else if (type == SplitInfo.SPLIT_TYPE_INTERVAL_ACTIVE
            || type == SplitInfo.SPLIT_TYPE_INTERVAL_OTHER
            || type == SplitInfo.SPLIT_TYPE_RUN_ACTIVE
            || type == SplitInfo.SPLIT_TYPE_WORKOUT_ROUND
            || type == SplitInfo.SPLIT_TYPE_ROUND_ACTIVE) {
            onRoundEvent(false);
        } else {
            onRoundEvent(null);
        }
    }

    // A round event: a rest begins (true), a round (false), or something else (null).
    function onRoundEvent(rest as Boolean?) as Void {
        _pendingLapAt = null;
        _lastSplitAt = System.getTimer();
        if (rest == null) {
            return;
        }
        if (rest) {
            startRest(timerNow());
            return;
        }
        // The first active round event may come right after the timer started round 1.
        if (_round == 0 || _inRest || _activeSplitThisRound) {
            nextActiveRound(timerNow());
        }
        _activeSplitThisRound = true;
    }

    function onTimerLap() as Void {
        // A round event just before belongs to this press and has done its work.
        // (System.getTimer() can be negative on a watch that has been on for weeks.)
        var split = _lastSplitAt;
        if (split != null && System.getTimer() - split <= LAP_WAIT_MS) {
            return;
        }
        if (_round > 0 && !_inRest) {
            // HIIT sends no event when a rest starts, so show it at once (2 s of waiting for one
            // was too slow for the owner, 2026-12-28). If an active round's event does follow, it
            // starts the next round from here.
            startRest(timerNow());
            WatchUi.requestUpdate();
            return;
        }
        if (!roundEvents) {
            nextActiveRound(timerNow());
            WatchUi.requestUpdate();
            return;
        }
        // After a rest, HIIT sends an event: wait for that.
        _pendingLapAt = System.getTimer();
        _lapTimer = timerNow();
    }

    // A lap in a rest that no round event followed: the next round, from the press.
    private function applyPendingLap() as Void {
        var at = _pendingLapAt;
        if (at == null || System.getTimer() - at < LAP_WAIT_MS) {
            return;
        }
        _pendingLapAt = null;
        if (_inRest || _round == 0) {
            nextActiveRound(_lapTimer);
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
        readEntries();
        var timer = info.timerTime;
        if (timer == null) {
            return;
        }
        updateClock(timer);
        // compute also runs while the timer is stopped: then the timer hasn't moved.
        var steps = ActivityMonitor.getInfo().steps;
        if (steps != null) {
            if (_measuring) {
                _runs[_runs.size() - 1].millis = timer - _phaseStartTimer;
            }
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
            run.addWalking(steps, Stride.walkLength(_heightCm));
        } else {
            _ranSteps += steps;
            _ranSecs += 1;
            run.addRunning(steps, stepLength(cadence), Calibration.band(cadence));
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
            if (step == 0) {
                onTimerReset();
            } else if (step == 1) {
                onTimerStart();
            } else if (step % 2 == 0) {
                startRest(timerNow());
            } else {
                nextActiveRound(timerNow());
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

    private function saveToFit() as Void {
        var total = 0.0;
        for (var i = 0; i < _runs.size(); i++) {
            var metres = runMetres(i);
            total += metres;
            if (i < _fitRuns.size()) {
                _fitRuns[i].setData(fitMetres(metres));
                _fitPaces[i].setData(paceText(metres, _runs[i].millis));
            }
        }
        var fitTotal = _fitTotal;
        if (fitTotal != null) {
            fitTotal.setData(fitMetres(total));
        }
    }

    // Minutes per km, 5:36, from Lap to Lap. From 10 minutes on, which is walking, only the minutes: there's
    // no room for more (PACE_SIZE). Empty for a run too short to say.
    function paceText(metres as Float, millis as Number) as String {
        if (metres < 50.0 || millis <= 0) {
            return "";
        }
        var secs = (millis / metres + 0.5).toNumber(); // thousandths of a second per metre
        if (secs < 600) {
            return timeText(secs);
        }
        var mins = (secs + 30) / 60;
        return mins < 100 ? mins.toString() : "";
    }

    // Whole metres that fit a UINT16 value (65535 means none).
    private function fitMetres(metres as Float) as Number {
        var m = (metres + 0.5).toNumber();
        return m > 65534 ? 65534 : m;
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
            var run = _runs.size() > 0 ? runMetres(_runs.size() - 1) : 0.0;
            label = "RUN " + runNumber(_round);
            value = distanceText(run);
            unit = distanceUnit();
        } else {
            label = "STRENGTH " + strengthNumber(_round);
            value = timeText(_shownSecs);
        }
        return [label, value, unit];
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

    private function distanceUnit() as String {
        return Settings.metric() ? "km" : "mi";
    }

    private function distanceText(metres as Float) as String {
        return (metres / Settings.unitMetres()).format("%.2f");
    }

    // Minutes and seconds, 0:00.
    private function timeText(secs as Number) as String {
        return (secs / 60).format("%d") + ":" + (secs % 60).format("%02d");
    }
}
