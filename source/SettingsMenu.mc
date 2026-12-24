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
            var view = new NumberView(key, item.getLabel());
            WatchUi.pushView(view, new NumberDelegate(key, item, view), WatchUi.SLIDE_LEFT);
        }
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

    function isSpeed(key as String) as Boolean {
        return key.equals("UsualSpeed");
    }

    function number(key as String) as Float {
        var v = Application.Properties.getValue(key);
        return (v instanceof Float || v instanceof Number || v instanceof Double) ? v.toFloat() : 0.0;
    }

    function unit(key as String) as String {
        var metric = System.getDeviceSettings().distanceUnits != System.UNIT_STATUTE;
        return isSpeed(key) ? (metric ? "km/h" : "mph") : (metric ? "km" : "mi");
    }

    function numberText(key as String) as String {
        var v = number(key);
        if (!isSpeed(key) && v <= 0.0) {
            return WatchUi.loadResource(Rez.Strings.NotEntered) as String;
        }
        return v.format(isSpeed(key) ? "%.1f" : "%.2f") + " " + unit(key);
    }

    // The number as the entry screen's parts: 12.5 km/h is [12, 5], 1.05 km is [1, 0, 5].
    function toDigits(key as String, value as Float) as Array<Number> {
        if (isSpeed(key)) {
            var tenths = (value * 10.0 + 0.5).toNumber();
            tenths = tenths < 30 ? 30 : (tenths > 309 ? 309 : tenths);
            return [tenths / 10, tenths % 10] as Array<Number>;
        }
        var h = (value * 100.0 + 0.5).toNumber();
        h = h < 0 ? 0 : (h > 2099 ? 2099 : h);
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

// Enters a speed (3.0 to 30.9) or a distance (0.00 to 20.99): the whole number, with the part being
// changed in blue. Garmin's own Picker shows only that part on the fenix 8, so 1.05 reads as 1, 0, 5.
class NumberView extends WatchUi.View {
    private var _label as String;
    private var _unit as String;
    private var _digits as Array<Number>;
    private var _first as Number; // lowest and highest whole number
    private var _last as Number;
    private var _at as Number = 0;

    function initialize(key as String, label as String) {
        View.initialize();
        _label = label;
        _unit = Settings.unit(key);
        _digits = Settings.toDigits(key, Settings.number(key));
        _first = Settings.isSpeed(key) ? 3 : 0;
        _last = Settings.isSpeed(key) ? 30 : 20;
    }

    // Up or down by one, going round at the ends.
    function change(by as Number) as Void {
        var low = _at == 0 ? _first : 0;
        var count = (_at == 0 ? _last : 9) - low + 1;
        _digits[_at] = low + (_digits[_at] - low + by + count) % count;
        WatchUi.requestUpdate();
    }

    // Moves to the next (1) or previous (-1) part. False when there is none.
    function move(by as Number) as Boolean {
        var to = _at + by;
        if (to < 0 || to >= _digits.size()) {
            return false;
        }
        _at = to;
        WatchUi.requestUpdate();
        return true;
    }

    function value() as Float {
        return Settings.fromDigits(_digits);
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
        dc.drawText(w / 2, h * 0.8, Graphics.FONT_XTINY, _unit, center);

        // The parts, with the dot after the first.
        var parts = [] as Array<String>;
        var width = 0;
        for (var i = 0; i < _digits.size(); i++) {
            parts.add(_digits[i].toString());
            width += dc.getTextWidthInPixels(parts[i], font);
        }
        var dot = dc.getTextWidthInPixels(".", font);
        var x = (w - width - dot) / 2;
        var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        for (var i = 0; i < parts.size(); i++) {
            var partW = dc.getTextWidthInPixels(parts[i], font);
            dc.setColor(i == _at ? Graphics.COLOR_BLUE : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, h / 2, font, parts[i], left);
            if (i == _at) {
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

    // Up and down arrows around the part being changed.
    private function arrows(dc as Graphics.Dc, x as Number, h as Number) as Void {
        var s = h / 40;
        var up = (h * 0.33).toNumber();
        var down = (h * 0.67).toNumber();
        dc.fillPolygon([[x, up - s], [x - s, up + s / 2], [x + s, up + s / 2]]);
        dc.fillPolygon([[x, down + s], [x - s, down - s / 2], [x + s, down - s / 2]]);
    }
}

// Up and Down change the number, Start goes to the next part and then saves, Back goes to the part
// before and then leaves without saving.
class NumberDelegate extends WatchUi.BehaviorDelegate {
    private var _key as String;
    private var _item as WatchUi.MenuItem;
    private var _view as NumberView;

    function initialize(key as String, item as WatchUi.MenuItem, view as NumberView) {
        BehaviorDelegate.initialize();
        _key = key;
        _item = item;
        _view = view;
    }

    function onPreviousPage() as Boolean {
        _view.change(1);
        return true;
    }

    function onNextPage() as Boolean {
        _view.change(-1);
        return true;
    }

    function onSelect() as Boolean {
        if (!_view.move(1)) {
            Settings.save(_key, _view.value());
            _item.setSubLabel(Settings.numberText(_key));
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
        return true;
    }

    function onBack() as Boolean {
        if (!_view.move(-1)) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
        return true;
    }
}
