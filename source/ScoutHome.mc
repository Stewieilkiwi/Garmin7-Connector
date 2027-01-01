using Toybox.Graphics;
using Toybox.Math;

// Home page: the number with its trend arrow, how old it is, the last three hours and, from the last day of the
// sensor, how long is left.
(:withHistory)
class ScoutHome {
    static var font = null;
    static var recentKey = "";
    static var recent = null;

    static function draw(view, dc, w, h) {
        var middle = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        if (!ScoutView.hasCurrentGlucose()) {
            view.drawBig(dc, w, h);
            if (!ScoutView.targetBound) { view.fitted(dc, h * 0.20, w * 0.72, "Stay near the sensor"); }
            return;
        }
        if (font == null) { font = pickFont(dc, w); }
        var now = ScoutReading.nowEpoch();
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.15, Graphics.FONT_TINY, ageText(ScoutView.effectiveGlucoseAgeSeconds()), middle);

        var level = trendLevel();
        var text = "" + ScoutView.glucoseValue;
        var x = level == null ? w / 2 : w * 0.45;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, h * 0.39, font, text, middle);
        if (level != null) {
            var right = x + dc.getTextWidthInPixels(text, font) / 2;
            ScoutArrow.draw(dc, right + w * 0.09, h * 0.39, w * 0.13, h * 0.14, level, w / 65, w * 0.04);
        }

        drawRecent(dc, w * 0.20, h * 0.59, w * 0.82, h * 0.78, now);
        var begin = ScoutSession.start();
        var warning = ScoutSensorPage.warning(begin, now);
        if (warning.length() > 0) {
            dc.setColor(0xFFFF00, Graphics.COLOR_TRANSPARENT);
            view.fitted(dc, h * 0.85, w * 0.66, warning);
        } else {
            dc.setColor(0x888888, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.86, Graphics.FONT_XTINY, "last 3 hours", middle);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    }

    // The widest digits that still leave room for the arrow beside three of them.
    static function pickFont(dc, w) {
        var fonts = [Graphics.FONT_NUMBER_MILD, Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_HOT, Graphics.FONT_NUMBER_THAI_HOT];
        var best = fonts[0];
        var bestWidth = 0;
        for (var i = 0; i < fonts.size(); i += 1) {
            var width = dc.getTextWidthInPixels("000", fonts[i]);
            if (width <= w * 0.58 && width > bestWidth) {
                best = fonts[i];
                bestWidth = width;
            }
        }
        return best;
    }

    static function ageText(seconds) {
        if (seconds < 0) { return ""; }
        if (seconds < 60) { return "now"; }
        return (seconds / 60).toNumber() + " min ago";
    }

    // -2 falling fast, -1 falling, 0 steady, 1 rising, 2 rising fast; null when unknown. Same source as "CGM".
    static function trendLevel() {
        var entry = ScoutReading.load();
        if (entry == null || entry[ScoutReading.SEQUENCE] != ScoutView.glucoseSequence) { return null; }
        var letter = ScoutRecent.letter(entry);
        if (letter.length() != 1) { return null; }
        var at = "DdnrR".find(letter);
        return at == null ? null : at - 2;
    }

    // The last three hours in small, with the colours of the history page. LOW and HIGH are always inside.
    static function drawRecent(dc, left, top, right, bottom, now) {
        var key = now / ScoutHistory.STEP_S + ":" + ScoutView.glucoseSequence;
        if (recent == null || !key.equals(recentKey)) {
            recent = ScoutHistory.values(3, now);
            recentKey = key;
        }
        var values = recent;
        var range = ScoutGraph.limits(values);
        if (range == null || values.size() < 2) { return; }
        var floor = (range[0] < ScoutGraph.LOW ? range[0] : ScoutGraph.LOW) - 10;
        var roof = (range[1] > ScoutGraph.HIGH ? range[1] : ScoutGraph.HIGH) + 10;
        var scale = (bottom - top) / (roof - floor).toFloat();
        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        var marks = [ScoutGraph.LOW, ScoutGraph.HIGH];
        for (var i = 0; i < marks.size(); i += 1) {
            var y = bottom - (marks[i] - floor) * scale;
            for (var x = left; x < right; x += 8) { dc.drawLine(x, y, x + 3, y); }
        }
        var step = (right - left) / (values.size() - 1).toFloat();
        dc.setPenWidth(3);
        var before = -1;
        var lastX = -1;
        var lastY = -1;
        for (var i = 0; i < values.size(); i += 1) {
            var v = values[i];
            if (v == 0) { continue; }
            var x = left + i * step;
            var y = bottom - (v - floor) * scale;
            dc.setColor(ScoutGraph.color(v), Graphics.COLOR_TRANSPARENT);
            if (before >= 0 && i - before <= ScoutGraph.JOIN) {
                dc.drawLine(left + before * step, bottom - (values[before] - floor) * scale, x, y);
            } else {
                dc.fillCircle(x, y, 2);
            }
            before = i;
            lastX = x;
            lastY = y;
        }
        dc.setPenWidth(1);
        if (lastX >= 0) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(lastX, lastY, 4);
        }
    }
}

// Trend arrow: a thin line with an open tip. Flat = steady, tilted = from 1 mg/dL per minute, steeper = from 2.
(:withHistory)
class ScoutArrow {
    // x, y = centre; room = the height it may take; pen = line width; head = length of the tip.
    static function draw(dc, x, y, width, room, level, pen, head) {
        var side = level < 0 ? -1 : 1;
        var steps = level * side;
        var angle = steps == 0 ? 0.0 : (steps == 1 ? 0.38 : 0.84);
        var c = Math.cos(angle);
        var s = Math.sin(angle);
        var length = width;
        if (steps > 0 && (room - pen) / s < width) { length = (room - pen) / s; }
        s = s * side;
        var tip = length / 2.0;
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setPenWidth(pen);
        line(dc, x, y, c, s, -tip, 0, tip, 0);
        line(dc, x, y, c, s, tip - head, -head * 0.75, tip, 0);
        line(dc, x, y, c, s, tip - head, head * 0.75, tip, 0);
        dc.setPenWidth(1);
        if (dc has :setAntiAlias) { dc.setAntiAlias(false); }
    }

    // From (a1, b1) to (a2, b2): a = along the arrow, b = sideways.
    static function line(dc, x, y, c, s, a1, b1, a2, b2) {
        dc.drawLine(x + a1 * c + b1 * s, y - a1 * s + b1 * c, x + a2 * c + b2 * s, y - a2 * s + b2 * c);
    }
}
