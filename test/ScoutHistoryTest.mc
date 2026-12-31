using Toybox.Application;
using Toybox.Test;

(:test, :withHistory)
class ScoutHistoryTestUtil {
    static const NOW = 1800000000;

    static function clean() {
        for (var i = 0; i < ScoutHistory.BLOCKS; i += 1) { Application.Storage.deleteValue("gh" + i); }
        ScoutSession.clear();
        ScoutGraph.reset();
        ScoutGraph.cached = null;
    }

    static function count(values) {
        var found = 0;
        for (var i = 0; i < values.size(); i += 1) { if (values[i] != 0) { found += 1; } }
        return found;
    }
}

(:test, :withHistory)
function testHistoryKeepsEveryReadingInItsSlot(logger) {
    ScoutHistoryTestUtil.clean();
    var now = ScoutHistoryTestUtil.NOW;
    ScoutHistory.add(101, now);
    ScoutHistory.add(102, now - 300);
    ScoutHistory.add(400, now - 3600);
    var values = ScoutHistory.values(3, now);
    return values.size() == 36 && values[35] == 101 && values[34] == 102 && values[23] == 400 &&
        ScoutHistoryTestUtil.count(values) == 3;
}

(:test, :withHistory)
function testHistoryForgetsOldBlocks(logger) {
    ScoutHistoryTestUtil.clean();
    var now = ScoutHistoryTestUtil.NOW;
    ScoutHistory.add(150, now - ScoutHistory.BLOCKS * 6 * 3600);
    return ScoutHistoryTestUtil.count(ScoutHistory.values(48, now)) == 0;
}

(:test, :withHistory)
function testHistoryRefusesImpossibleValues(logger) {
    ScoutHistoryTestUtil.clean();
    var now = ScoutHistoryTestUtil.NOW;
    ScoutHistory.add(0, now);
    ScoutHistory.add(-1, now);
    ScoutHistory.add(0x1000, now);
    ScoutHistory.add(120, 0);
    return ScoutHistoryTestUtil.count(ScoutHistory.values(3, now)) == 0;
}

(:test, :withHistory)
function testGraphNeverHidesAnOutOfRangeReading(logger) {
    var points = ScoutGraph.squash([100, 60, 110, 0, 120, 250, 130, 140, 0, 0, 0, 0], 4);
    return points.size() == 3 && points[0] == 60 && points[1] == 250 && points[2] == 0;
}

(:test, :withHistory)
function testGraphZoomStopsAtBothEnds(logger) {
    ScoutGraph.reset();
    ScoutGraph.zoom(false);
    var ok = ScoutGraph.span == 0;
    for (var i = 0; i < 9; i += 1) { ScoutGraph.zoom(true); }
    ok = ok && ScoutGraph.span == 4;
    ScoutGraph.longer();
    return ok && ScoutGraph.span == 0;
}

(:test, :withHistory)
function testHistoryPageOpensZoomsAndCloses(logger) {
    ScoutHistoryTestUtil.clean();
    ScoutView.dashboardShown = true;
    ScoutView.page = 0;
    var ok = !ScoutView.leaveHistory() && ScoutView.tap() && ScoutView.page == 2;
    ScoutView.scrollKey(true);
    ok = ok && ScoutGraph.span == 1 && ScoutView.page == 2;
    ok = ok && ScoutView.leaveHistory() && ScoutView.page == 0;
    ScoutView.scrollKey(true);
    ok = ok && ScoutView.page == 1;
    ScoutView.scrollKey(true);
    ok = ok && ScoutView.page == 3;
    ScoutView.scrollKey(true);
    ok = ok && ScoutView.page == 0;
    ScoutView.dashboardShown = false;
    return ok && !ScoutView.tap() && !ScoutView.scrollKey(true);
}

(:test, :withHistory)
function testSensorDatesComeFromItsClock(logger) {
    ScoutHistoryTestUtil.clean();
    var now = ScoutHistoryTestUtil.NOW;
    ScoutSession.note(3600, now);
    var begin = ScoutSession.start();
    ScoutSession.note(3660, now + 90);            // 30 s of drift: same sensor
    var ok = begin == now - 3600 && ScoutSession.start() == begin;
    ScoutSession.note(-1, now);
    ok = ok && ScoutSession.start() == begin;
    var end = begin + ScoutSession.LIFE_S;
    ok = ok && ScoutSensorPage.left(begin, end - 90000).equals("1 d 1 h left") &&
        ScoutSensorPage.left(begin, end).equals("grace 12 h 0 min") &&
        ScoutSensorPage.left(begin, end + ScoutSession.GRACE_S).equals("ended");
    ScoutHistoryTestUtil.clean();
    return ok && ScoutSession.start() == null;
}
