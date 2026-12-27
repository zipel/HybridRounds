import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The field's settings on the watch (the activity's settings > Connect IQ Fields). They are the
// same properties as the phone's settings, which a build copied over USB doesn't get.
class SettingsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => Rez.Strings.AppName});
        addItem(new WatchUi.MenuItem(Rez.Strings.StartWithTitle, Settings.startWithText(), "StartWith", null));
        addItem(new WatchUi.MenuItem(Rez.Strings.MenuSpeed, Settings.numberText("UsualSpeed"), "UsualSpeed", null));
        var titles = [Rez.Strings.MenuRun1, Rez.Strings.MenuRun2, Rez.Strings.MenuRun3, Rez.Strings.MenuRun4];
        for (var i = 0; i < titles.size(); i++) {
            var key = "Run" + (i + 1);
            addItem(new WatchUi.MenuItem(titles[i], Settings.numberText(key), key, null));
        }
        addItem(new WatchUi.ToggleMenuItem(Rez.Strings.ShowEventsTitle, null, "ShowEvents",
            Settings.showsTestInfo(), null));
    }
}

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var key = item.getId() as String;
        if (item instanceof WatchUi.ToggleMenuItem) {
            Settings.save(key, item.isEnabled());
        } else if (key.equals("StartWith")) {
            Settings.save(key, Settings.startsWithStrength() ? 0 : 1);
            item.setSubLabel(Settings.startWithText());
        } else {
            var entry = new NumberEntry(key);
            WatchUi.pushView(new NumberView(entry, item.getLabel()), new NumberDelegate(entry, item), WatchUi.SLIDE_LEFT);
        }
    }
}

// A number being entered digit by digit: a speed (3.0 to 30.9) or a distance (0.00 to 9.99).
class NumberEntry {
    var key as String;
    var digits as Array<Number>; // the whole number first, as in 12.5: [12, 5]
    var at as Number = 0;        // the one being changed

    // Starts at the setting's value, or for a run not entered yet, at the watch's distance.
    function initialize(settingKey as String) {
        key = settingKey;
        var v = Settings.number(key);
        var watch = Settings.isSpeed(key) ? null : Settings.measured(key);
        digits = Settings.toDigits(key, v <= 0.0 && watch != null ? watch : v);
    }

    // Up or down by one, going round at the ends.
    function change(by as Number) as Void {
        var speed = at == 0 && Settings.isSpeed(key);
        var low = speed ? 3 : 0;
        var count = (speed ? 30 : 9) - low + 1;
        digits[at] = low + (digits[at] - low + by + count) % count;
    }

    // To the next (1) or previous (-1) digit. False when there is none.
    function move(by as Number) as Boolean {
        var to = at + by;
        if (to < 0 || to >= digits.size()) {
            return false;
        }
        at = to;
        return true;
    }

    function value() as Float {
        return Settings.fromDigits(digits);
    }

    // What a tap at this height means: 1 for the arrow up, -1 for the arrow down, 0 for the number
    // between them. The whole width counts, as the arrows are small for a finger.
    static function tapped(y as Number, height as Number) as Number {
        return y < height * 0.4 ? 1 : (y > height * 0.6 ? -1 : 0);
    }
}

// Shows the whole number, with the digit being changed in blue between two arrows. Garmin's own
// Picker shows only that digit on the fenix 8, so 1.05 reads as 1, 0, 5.
class NumberView extends WatchUi.View {
    private var _entry as NumberEntry;
    private var _label as String;

    function initialize(entry as NumberEntry, label as String) {
        View.initialize();
        _entry = entry;
        _label = label;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.clearClip(); // the field's own box may still limit the drawing
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var w = dc.getWidth();
        var h = dc.getHeight();
        var font = Graphics.FONT_NUMBER_MEDIUM;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.drawText(w / 2, h * 0.2, Graphics.FONT_XTINY, _label, center);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.8, Graphics.FONT_XTINY, Settings.unit(_entry.key), center);

        // The digits, with the dot after the whole number.
        var digits = _entry.digits;
        var parts = [] as Array<String>;
        var width = 0;
        for (var i = 0; i < digits.size(); i++) {
            parts.add(digits[i].toString());
            width += dc.getTextWidthInPixels(parts[i], font);
        }
        var dot = dc.getTextWidthInPixels(".", font);
        var x = (w - width - dot) / 2;
        var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        for (var i = 0; i < parts.size(); i++) {
            var partW = dc.getTextWidthInPixels(parts[i], font);
            var now = i == _entry.at;
            dc.setColor(now ? Graphics.COLOR_BLUE : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, h / 2, font, parts[i], left);
            if (now) {
                arrows(dc, x + partW / 2, h);
            }
            x += partW;
            if (i == 0) {
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                dc.drawText(x, h / 2, font, ".", left);
                x += dot;
            }
        }
    }

    // Above and below the digit being changed.
    private function arrows(dc as Graphics.Dc, x as Number, h as Number) as Void {
        var s = h / 24;
        var up = (h * 0.32).toNumber();
        var down = (h * 0.68).toNumber();
        dc.fillPolygon([[x, up - s], [x - s, up + s / 2], [x + s, up + s / 2]]);
        dc.fillPolygon([[x, down + s], [x - s, down - s / 2], [x + s, down - s / 2]]);
    }
}

// Up and Down change the digit, and so do taps on the arrows and swipes. Start or a tap on the number
// goes to the next digit and after the last one saves. Back goes to the one before and from the
// first one leaves without saving.
class NumberDelegate extends WatchUi.BehaviorDelegate {
    private var _entry as NumberEntry;
    private var _item as WatchUi.MenuItem; // the setting's line in SettingsMenu
    private var _buttonDown as Boolean = false;

    function initialize(entry as NumberEntry, item as WatchUi.MenuItem) {
        BehaviorDelegate.initialize();
        _entry = entry;
        _item = item;
    }

    function onPreviousPage() as Boolean {
        _entry.change(1);
        return reopen();
    }

    function onNextPage() as Boolean {
        _entry.change(-1);
        return reopen();
    }

    function onKeyPressed(event as WatchUi.KeyEvent) as Boolean {
        _buttonDown = true;
        return false;
    }

    // The Start button, or a tap, which comes here first and without its position. Declined, it goes
    // on to onTap, which has it (SDK docs, BehaviorDelegate).
    function onSelect() as Boolean {
        return _buttonDown ? next() : false;
    }

    // Start on a watch that doesn't report the button going down.
    function onKey(event as WatchUi.KeyEvent) as Boolean {
        return event.getKey() == WatchUi.KEY_ENTER ? next() : false;
    }

    function onTap(event as WatchUi.ClickEvent) as Boolean {
        var by = NumberEntry.tapped(event.getCoordinates()[1], System.getDeviceSettings().screenHeight);
        if (by == 0) {
            return next();
        }
        _entry.change(by);
        return reopen();
    }

    private function next() as Boolean {
        if (_entry.move(1)) {
            return reopen();
        }
        Settings.save(_entry.key, _entry.value());
        _item.setSubLabel(Settings.numberText(_entry.key));
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    function onBack() as Boolean {
        if (_entry.move(-1)) {
            return reopen();
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    // Shows the change. On a real watch, WatchUi.requestUpdate() does nothing in a data field's
    // settings: a screen is drawn when it opens, and then stands still (a fenix 8 in the first
    // class, 2026-12-27). So this one closes and opens again, as other data fields do
    // (docs/data-field-limits.md). The simulator redraws either way.
    private function reopen() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        WatchUi.pushView(new NumberView(_entry, _item.getLabel()), new NumberDelegate(_entry, _item), WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}

// Reads, writes and words the settings.
module Settings {
    // Saves a setting and tells the field, if it is on screen behind the menu.
    function save(key as String, value as Application.Properties.ValueType) as Void {
        Application.Properties.setValue(key, value);
        Application.getApp().onSettingsChanged();
    }

    function startsWithStrength() as Boolean {
        var v = Application.Properties.getValue("StartWith");
        return (v instanceof Number) && v == 1;
    }

    function showsTestInfo() as Boolean {
        var v = Application.Properties.getValue("ShowEvents");
        return !(v instanceof Boolean) || v;
    }

    function startWithText() as String {
        return WatchUi.loadResource(startsWithStrength() ? Rez.Strings.Strength : Rez.Strings.Run) as String;
    }

    function metric() as Boolean {
        return System.getDeviceSettings().distanceUnits != System.UNIT_STATUTE;
    }

    // Metres per km, or per mile if the watch uses miles.
    function unitMetres() as Float {
        return metric() ? 1000.0 : 1609.344;
    }

    function isSpeed(key as String) as Boolean {
        return key.equals("UsualSpeed");
    }

    // A number setting: the treadmill speed or a run's distance. On phones that write decimals with a
    // comma, the Connect IQ app has taken 8,5 for 85 or more (docs/data-field-limits.md). So a value
    // too large to be true gets its decimals back: a speed over 30.9, a run of 10 km (mi) or more.
    function number(key as String) as Float {
        var v = Application.Properties.getValue(key);
        var n = (v instanceof Float || v instanceof Number || v instanceof Double) ? v.toFloat() : 0.0;
        var limit = isSpeed(key) ? 31.0 : 10.0;
        for (var i = 0; i < 9 && n >= limit; i++) {
            n /= 10.0;
        }
        return n < 0.0 || n >= limit ? 0.0 : n;
    }

    // What the field measured for this run of the last class, in km or miles, or null.
    function measured(key as String) as Float? {
        var run = key.substring(3, null);
        var metres = Calibration.measured((run as String).toNumber() as Number - 1);
        return metres != null ? metres / unitMetres() : null;
    }

    function unit(key as String) as String {
        return isSpeed(key) ? (metric() ? "km/h" : "mph") : (metric() ? "km" : "mi");
    }

    // The setting's value for its line in the menu. A run also shows what the watch measured.
    function numberText(key as String) as String {
        var v = number(key);
        if (isSpeed(key)) {
            return v.format("%.1f") + " " + unit(key);
        }
        var watch = measured(key);
        var entered = v.format("%.2f") + " " + unit(key);
        if (watch == null) {
            return v > 0.0 ? entered : text(Rez.Strings.NotEntered);
        }
        return v > 0.0 ? Lang.format(text(Rez.Strings.EnteredAndWatch), [entered, watch.format("%.2f")])
            : Lang.format(text(Rez.Strings.WatchOnly), [watch.format("%.2f") + " " + unit(key)]);
    }

    function text(id as ResourceId) as String {
        return WatchUi.loadResource(id) as String;
    }

    // The digits to enter: 12.5 km/h is [12, 5], 1.05 km is [1, 0, 5].
    function toDigits(key as String, value as Float) as Array<Number> {
        if (isSpeed(key)) {
            var tenths = (value * 10.0 + 0.5).toNumber();
            tenths = tenths < 30 ? 30 : (tenths > 309 ? 309 : tenths);
            return [tenths / 10, tenths % 10] as Array<Number>;
        }
        var h = (value * 100.0 + 0.5).toNumber();
        h = h < 0 ? 0 : (h > 999 ? 999 : h);
        return [h / 100, h / 10 % 10, h % 10] as Array<Number>;
    }

    function fromDigits(digits as Array<Number>) as Float {
        var v = digits[0].toFloat();
        var share = 0.1;
        for (var i = 1; i < digits.size(); i++) {
            v += digits[i] * share;
            share /= 10.0;
        }
        return v;
    }
}
