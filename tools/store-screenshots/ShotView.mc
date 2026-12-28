import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Shown by run.sh in place of HybridRoundsView, in the simulator's 1 Field layout. It draws a fenix 8
// 47mm's 5-field screen: the real field in Field 2, and stand-ins with made-up values for the
// watch's own fields around it. It moves on by itself every HOLD seconds, over and over, and logs
// "SHOT <n> <name>". The settings menu is the app's own (Settings > Trigger App Settings).
class ShotView extends WatchUi.DataField {
    const HOLD = 12;
    const NAMES = ["run", "rest", "strength"] as Array<String>;
    // Timer, heart rate, calories and time of day beside each.
    const OTHERS = [
        ["19:24", "158", "187", "18:21"],
        ["22:07", "141", "214", "18:24"],
        ["26:12", "149", "251", "18:28"]
    ] as Array<Array<String> >;

    var field;
    var buffer;
    var ticks as Number = 0;
    var step as Number = 0;

    function initialize() {
        DataField.initialize();
        Application.Storage.clearValues();
        Application.Properties.setValue("StartWith", 1);
        Application.Properties.setValue("UsualSpeed", 10.0);
        Application.Properties.setValue("Run1", 1.3);
        Application.Properties.setValue("Run2", 0.0);
        Application.Properties.setValue("Run3", 0.0);
        Application.Properties.setValue("Run4", 0.0);
        // Runs 1 and 2 as the watch measured them, for the settings menu.
        Calibration.saveLastClass([[1240.0, 0.0, [0, 0, 1300, 0, 0]], [1180.0, 0.0, [0, 0, 1240, 0, 0]], null, null]);
        field = new HybridRoundsView(false);
        buffer = Graphics.createBufferedBitmap({:width => 454, :height => 109}).get();
        show();
    }

    // HybridRoundsApp calls this after a change in the settings menu.
    function loadSettings() as Void {
    }

    // Start with strength: rounds 4 and 5 are Run 2 and Strength 3.
    function show() as Void {
        var run = new RunLog();
        run.metres = 840.0;
        field._runs = [new RunLog(), run];
        field._round = step == 2 ? 5 : 4;
        field._inRest = step == 1;
        field._shownSecs = step == 1 ? 42 : 185;
        System.println("SHOT " + (step + 1) + " " + NAMES[step]);
    }

    function compute(info) as Void {
        ticks++;
        if (ticks % HOLD == 0) {
            step = (step + 1) % NAMES.size();
            show();
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var o = OTHERS[step];
        other(dc, 227, 21, "Timer", o[0]);
        other(dc, 126, 236, "Heart Rate", o[1]);
        other(dc, 328, 236, "Calories", o[2]);
        other(dc, 227, 350, "Time of Day", o[3]);
        dc.setColor(0x55AAFF, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, 113, 454, 3);
        dc.fillRectangle(0, 225, 454, 3);
        dc.fillRectangle(0, 340, 454, 3);
        dc.fillRectangle(225, 228, 3, 112);
        field.onUpdate(buffer.getDc());
        dc.drawBitmap(0, 116, buffer);
    }

    private function other(dc as Graphics.Dc, x as Number, y as Number, label as String, value as String) as Void {
        var small = Graphics.FONT_XTINY;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - 10, small, label, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + 60, Graphics.FONT_NUMBER_MILD, value,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
