import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The field's settings on the watch (the activity's settings > Connect IQ Fields). They are the
// same properties as the phone's settings, which a build copied over USB doesn't get.
//
// Only Garmin's own menus are used here. On a real watch, WatchUi.requestUpdate() does nothing in a
// data field's settings, so a screen that draws a changing number itself stands still (a fenix 8 in
// the first class, 2026-12-27; docs/data-field-limits.md). The simulator doesn't show this.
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
            // Speeds in steps of 0.5. Distances in steps of 0.1 first; NumberDelegate goes on.
            var per = Settings.isSpeed(key) ? 2 : 10;
            WatchUi.pushView(new NumberMenu(key, per, null), new NumberDelegate(key, per, item), WatchUi.SLIDE_LEFT);
        }
    }
}

// A list of numbers for a setting, in steps of 1/per, with the current one in focus:
// speeds from 3 to 30, distances from 0.1 to 9.9 (with "Not entered" on top), or with a tenth given,
// the ten hundredths in it: 1.5 km has 1.50 to 1.59 km.
class NumberMenu extends WatchUi.Menu2 {
    function initialize(key as String, per as Number, tenth as Number?) {
        var first = 0;
        var last = 99;
        if (tenth != null) {
            first = tenth * 10;
            last = first + 9;
        } else if (Settings.isSpeed(key)) {
            first = 3 * per;
            last = 30 * per;
        }
        Menu2.initialize({:title => Settings.title(key)});
        for (var i = first; i <= last; i++) {
            addItem(new WatchUi.MenuItem(Settings.choiceText(key, i, per), null, i, null));
        }
        setFocus(Settings.focus(key, first, last, per));
    }
}

class NumberDelegate extends WatchUi.Menu2InputDelegate {
    private var _key as String;
    private var _per as Number;
    private var _item as WatchUi.MenuItem; // the setting's line in SettingsMenu

    function initialize(key as String, per as Number, item as WatchUi.MenuItem) {
        Menu2InputDelegate.initialize();
        _key = key;
        _per = per;
        _item = item;
    }

    function onSelect(chosen as WatchUi.MenuItem) as Void {
        var number = chosen.getId() as Number;
        if (_per == 10 && number > 0) {
            WatchUi.pushView(new NumberMenu(_key, 100, number), new NumberDelegate(_key, 100, _item), WatchUi.SLIDE_LEFT);
            return;
        }
        Settings.save(_key, number.toFloat() / _per);
        _item.setSubLabel(Settings.numberText(_key));
        // Back to SettingsMenu.
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        if (_per == 100) {
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
    }

    // To the list before, without saving.
    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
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

    function number(key as String) as Float {
        var v = Application.Properties.getValue(key);
        return (v instanceof Float || v instanceof Number || v instanceof Double) ? v.toFloat() : 0.0;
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

    // A list's title: "Treadmill speed", "Run 1".
    function title(key as String) as String {
        return isSpeed(key) ? text(Rez.Strings.MenuSpeed) : text(Rez.Strings.Run) + " " + key.substring(3, null);
    }

    // A line in a list: number is in steps of 1/per.
    function choiceText(key as String, number as Number, per as Number) as String {
        if (number == 0) {
            return text(Rez.Strings.NotEntered);
        }
        return (number.toFloat() / per).format(per == 100 ? "%.2f" : "%.1f") + " " + unit(key);
    }

    // Where a list from first to last (in steps of 1/per) opens: at the setting's value, or for a
    // run not entered yet, at the watch's distance. At the top if that isn't in the list.
    function focus(key as String, first as Number, last as Number, per as Number) as Number {
        var v = number(key);
        var watch = isSpeed(key) ? null : measured(key);
        if (v <= 0.0 && watch != null) {
            v = watch;
        }
        // The nearest half for a speed; for a distance the tenth or hundredth that it shows.
        var hundredths = (v * 100.0 + 0.5).toNumber();
        var at = isSpeed(key) ? (v * per + 0.5).toNumber() : hundredths * per / 100;
        return at < first || at > last ? 0 : at - first;
    }
}
