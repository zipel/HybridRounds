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

    // Settings changed in the watch's activity settings or the phone's Connect IQ app.
    function onSettingsChanged() as Void {
        var view = _view;
        if (view != null) {
            view.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
