using Toybox.Application;
using Toybox.Lang;

// Recent readings and the rate given by the sensor, used for the trend letter published to watch faces.
(:background)
class ScoutRecent {
    static const KEY = "g7Recent";
    static const SLOTS = 12;
    static const STEP_S = 300;
    static const NO_RATE = 127;   // the sensor does not know it yet
    static const FAST = 20;       // tenths of mg/dL per minute
    static const SLOW = 10;

    // [sequence, rate, time, value, time, value, ...] from the oldest to the newest
    static function load() {
        var saved = null;
        try { saved = Application.Storage.getValue(KEY); } catch (e) { saved = null; }
        if (!(saved instanceof Lang.Array) || saved.size() < 4 || saved.size() % 2 != 0) { return null; }
        for (var i = 0; i < saved.size(); i += 1) {
            if (!(saved[i] instanceof Lang.Number)) { return null; }
        }
        return saved;
    }

    static function add(mgdl, sequence, measured, rate) {
        var before = load();
        var next = [sequence, rate];
        if (before != null) {
            for (var i = 2; i < before.size(); i += 2) {
                var age = measured - before[i];
                // Drop the ones that are too old and the same reading asked twice.
                if (age > STEP_S / 2 && age < SLOTS * STEP_S - STEP_S / 2) { next.addAll([before[i], before[i + 1]]); }
            }
        }
        next.addAll([measured, mgdl]);
        try { Application.Storage.setValue(KEY, next); } catch (e) { }
    }

    static function clear() {
        try { Application.Storage.deleteValue(KEY); } catch (e) { }
    }

    // R rising fast, r rising, n steady, d falling, D falling fast; empty when unknown.
    static function letter(entry) {
        var saved = load();
        if (saved == null || saved[0] != entry[ScoutReading.SEQUENCE]) { return ""; }
        var rate = saved[1];
        if (rate == NO_RATE) { rate = measuredRate(saved); }
        if (rate == null) { return ""; }
        if (rate >= FAST) { return "R"; }
        if (rate >= SLOW) { return "r"; }
        if (rate <= -FAST) { return "D"; }
        if (rate <= -SLOW) { return "d"; }
        return "n";
    }

    // Without the sensor's rate: difference from the previous reading, if it is 5 or 10 minutes old.
    static function measuredRate(saved) {
        var n = saved.size();
        if (n < 6) { return null; }
        var seconds = saved[n - 2] - saved[n - 4];
        if (seconds < 240 || seconds > 660) { return null; }
        return (saved[n - 1] - saved[n - 3]) * 600 / seconds;
    }
}
