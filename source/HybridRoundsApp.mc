import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class HybridRoundsApp extends Application.AppBase {
    private var _view as HybridRoundsView?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var view = new HybridRoundsView(true);
        _view = view;
        return [view];
    }

    // The settings menu on the watch.
    function getSettingsView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] or Null {
        return [new SettingsMenu(), new SettingsMenuDelegate()];
    }

    // Settings changed in the phone's Connect IQ app, or in the menu above (it calls this).
    function onSettingsChanged() as Void {
        var view = _view;
        if (view != null) {
            view.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
