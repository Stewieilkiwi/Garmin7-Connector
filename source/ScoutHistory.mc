using Toybox.Application;
using Toybox.Lang;

// History: one slot every 5 minutes, two readings per number (12 bits each, 0 = missing).
// Kept in 13 blocks of 6 hours, so each reading rewrites a single block of about 200 bytes. Less than 3 KB in all.
(:background, :withHistory)
class ScoutHistory {
    static const STEP_S = 300;
    static const PER_BLOCK = 72;
    static const BLOCKS = 13;     // 78 hours; the screen shows up to 48
    static const MAX_VALUE = 0xFFF;

    static function key(block) { return "gh" + (block % BLOCKS); }

    // A block is reused after 78 hours: it counts only if it really belongs to those six hours.
    static function read(block) {
        var data = null;
        try { data = Application.Storage.getValue(key(block)); } catch (e) { data = null; }
        if (!(data instanceof Lang.Array) || data.size() != 1 + PER_BLOCK / 2 || data[0] != block) { return null; }
        return data;
    }

    static function add(mgdl, measured) {
        if (mgdl < 1 || mgdl > MAX_VALUE || measured <= 0) { return; }
        var slot = measured / STEP_S;
        var block = slot / PER_BLOCK;
        var at = slot % PER_BLOCK;
        var data = read(block);
        if (data == null) {
            data = [block];
            for (var i = 0; i < PER_BLOCK / 2; i += 1) { data.add(0); }
        }
        var shift = at % 2 == 0 ? 0 : 12;
        var place = 1 + at / 2;
        data[place] = (data[place] & ~(MAX_VALUE << shift)) | (mgdl << shift);
        try { Application.Storage.setValue(key(block), data); } catch (e) { }
    }

    // The last 'hours' hours, from the oldest slot to the current one.
    static function values(hours, now) {
        var count = hours * 12;
        var out = new [count];
        var slot = now / STEP_S - count + 1;
        var i = 0;
        // One block at a time: the watch stops an app that computes too much in one go.
        while (i < count) {
            var at = slot % PER_BLOCK;
            var data = read(slot / PER_BLOCK);
            var stop = i + PER_BLOCK - at;
            if (stop > count) { stop = count; }
            slot += stop - i;
            while (i < stop) {
                if (data == null) {
                    out[i] = 0;
                } else {
                    out[i] = (data[1 + at / 2] >> (at % 2 * 12)) & MAX_VALUE;
                    at += 1;
                }
                i += 1;
            }
        }
        return out;
    }

    // First run after an update: start from the last hour, which was already stored.
    static function seed(now) {
        if (read(now / STEP_S / PER_BLOCK) != null) { return; }
        var recent = ScoutRecent.load();
        if (recent == null) { return; }
        for (var i = 2; i < recent.size(); i += 2) { add(recent[i + 1], recent[i]); }
    }
}
