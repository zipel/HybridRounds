import Toybox.Activity;
import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// Round tracking, run with ./build.sh test. Distance and drawing need a real activity.
(:test)
module Tests {
    function split(type as Number) as Activity.SplitInfo {
        var s = new Activity.SplitInfo();
        s.splitType = type as SplitInfo.SplitType;
        return s;
    }

    function view(strengthFirst as Boolean) as HybridRoundsView {
        Application.Properties.setValue("StartWith", strengthFirst ? 1 : 0);
        Application.Properties.setValue("ShowEvents", false);
        return new HybridRoundsView(false);
    }

    function expect(logger as Test.Logger, v as HybridRoundsView, label as String, value as String) as Boolean {
        var t = v.phaseTexts();
        logger.debug(t[0] + " | " + t[1]);
        return t[0].find(label) == 0 && t[1].equals(value);
    }

    (:test)
    function runFirstWithRoundEvents(logger as Test.Logger) as Boolean {
        var v = view(false);
        var ok = expect(logger, v, "START WITH", "Run");
        v.onTimerStart();
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_ACTIVE)); // first round's own event
        ok = ok && expect(logger, v, "RUN 1", "0.00");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_REST));
        ok = ok && expect(logger, v, "REST", "Strength 1");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_ACTIVE));
        ok = ok && expect(logger, v, "STRENGTH 1", "0.00");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_REST));
        ok = ok && expect(logger, v, "REST", "Run 2");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_ROUND_ACTIVE));
        ok = ok && expect(logger, v, "RUN 2", "0.00");
        return ok;
    }

    (:test)
    function strengthFirstNoRests(logger as Test.Logger) as Boolean {
        var v = view(true);
        var ok = expect(logger, v, "START WITH", "Strength");
        v.onTimerStart();
        ok = ok && expect(logger, v, "STRENGTH 1", "0.00");
        // Back-to-back active rounds with no rest between them.
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_INTERVAL_ACTIVE));
        ok = ok && expect(logger, v, "STRENGTH 1", "0.00");
        v.onTimerSplitStart(split(SplitInfo.SPLIT_TYPE_INTERVAL_ACTIVE));
        ok = ok && expect(logger, v, "RUN 1", "0.00");
        v.onTimerReset();
        ok = ok && expect(logger, v, "START WITH", "Strength");
        return ok;
    }
}
