using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Time;
using Toybox.Time.Gregorian;

// History page: 3, 6, 12, 24 or 48 hours. A tap goes to the next length; the keys zoom out and in.
(:withHistory)
class ScoutGraph {
    static const AVAILABLE = true;
    static const SPANS = [3, 6, 12, 24, 48];
    static const LOW = 80;        // mg/dL, dashed lines and colours only: this app has no alarms
    static const HIGH = 180;
    static const JOIN = 3;        // up to 15 minutes without readings the line goes on, beyond that it breaks
    static const MERGE = [1, 1, 1, 2, 4];   // readings per point: never more than 144 points on the screen
    static const GREEN = 0x00FF00;
    static const YELLOW = 0xFFFF00;

    static var span = 0;
    static var cachedKey = "";
    static var cached = null;     // [points, [min, max] or null]

    static function reset() { span = 0; }
    static function longer() { span = (span + 1) % SPANS.size(); }

    // With the keys it is a zoom: it stops at both ends instead of starting over. UP = closer, DOWN = more hours.
    static function zoom(out) {
        span += out ? 1 : -1;
        if (span < 0) { span = 0; }
        if (span >= SPANS.size()) { span = SPANS.size() - 1; }
    }

    static function color(value) { return value < LOW ? GREEN : (value > HIGH ? YELLOW : Graphics.COLOR_WHITE); }

    static function load(now) {
        var wanted = span + ":" + now / ScoutHistory.STEP_S + ":" + ScoutView.glucoseSequence;
        if (cached == null || !wanted.equals(cachedKey)) {
            var values = ScoutHistory.values(SPANS[span], now);
            cached = [squash(values, MERGE[span]), limits(values)];
            cachedKey = wanted;
        }
        return cached;
    }

    // Several readings in one point: the one out of range wins, so no high or low disappears.
    static function squash(values, size) {
        if (size == 1) { return values; }
        var out = new [values.size() / size];
        for (var p = 0; p < out.size(); p += 1) {
            var least = 0;
            var most = 0;
            var last = 0;
            for (var i = p * size; i < (p + 1) * size; i += 1) {
                var v = values[i];
                if (v == 0) { continue; }
                if (least == 0 || v < least) { least = v; }
                if (v > most) { most = v; }
                last = v;
            }
            out[p] = least < LOW ? least : (most > HIGH ? most : last);
        }
        return out;
    }

    // [min, max], or null without readings
    static function limits(values) {
        var least = 0;
        var most = 0;
        for (var i = 0; i < values.size(); i += 1) {
            var v = values[i];
            if (v == 0) { continue; }
            if (least == 0 || v < least) { least = v; }
            if (v > most) { most = v; }
        }
        return least == 0 ? null : [least, most];
    }

    static function draw(dc, w, h, now) {
        var data = load(now);
        var values = data[0];
        var range = data[1];
        var middle = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.drawText(w / 2, h * 0.11, Graphics.FONT_SMALL, SPANS[span] + " hours", middle);
        drawDots(dc, w, h);
        if (range == null) {
            dc.drawText(w / 2, h * 0.45, Graphics.FONT_TINY, "No readings yet", middle);
            dc.drawText(w / 2, h * 0.57, Graphics.FONT_XTINY, "One every 5 minutes", middle);
            return;
        }
        var left = w * 0.17;
        var right = w * 0.95;
        var top = h * 0.24;
        var bottom = h * 0.70;
        var floor = range[0] < 60 ? 40 : 60;
        var roof = range[1] > 280 ? 400 : (range[1] > 220 ? 300 : 220);
        var scale = (bottom - top) / (roof - floor);

        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        var marks = [LOW, HIGH];
        for (var i = 0; i < marks.size(); i += 1) {
            var y = bottom - (marks[i] - floor) * scale;
            for (var x = left; x < right; x += 8) { dc.drawLine(x, y, x + 3, y); }
            dc.drawText(left - 5, y, Graphics.FONT_XTINY, "" + marks[i], Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        dc.drawText(left + 8, h * 0.755, Graphics.FONT_XTINY, clock(now - SPANS[span] * 3600), Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(right - 14, h * 0.755, Graphics.FONT_XTINY, clock(now), Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        var step = (right - left) / (values.size() - 1).toFloat();
        dc.setPenWidth(span < 3 ? 4 : 2);
        var join = JOIN / MERGE[span];
        if (join < 1) { join = 1; }
        var before = -1;
        for (var i = 0; i < values.size(); i += 1) {
            var v = values[i];
            if (v == 0) { continue; }
            var x = left + i * step;
            var y = bottom - (v - floor) * scale;
            dc.setColor(color(v), Graphics.COLOR_TRANSPARENT);
            if (before >= 0 && i - before <= join) {
                dc.drawLine(left + before * step, bottom - (values[before] - floor) * scale, x, y);
            } else {
                dc.fillCircle(x, y, span < 3 ? 2 : 1);
            }
            before = i;
        }
        dc.setPenWidth(1);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.845, Graphics.FONT_XTINY, "min " + range[0] + "   max " + range[1], middle);
    }

    // Dots at the bottom: the full one tells which length is shown.
    static function drawDots(dc, w, h) {
        for (var i = 0; i < SPANS.size(); i += 1) {
            var x = w / 2 + (i * 2 - SPANS.size() + 1) * 6;
            dc.setColor(i == span ? Graphics.COLOR_WHITE : 0x555555, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, h * 0.93, i == span ? 4 : 3);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    }

    static function clock(epoch) {
        var t = Gregorian.info(new Time.Moment(epoch), Time.FORMAT_SHORT);
        return t.hour.format("%02d") + ":" + t.min.format("%02d");
    }
}
