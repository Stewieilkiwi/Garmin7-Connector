using Toybox.Application;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Time;
using Toybox.Time.Gregorian;

// When the sensor was started and until when it works. The sensor itself tells it with every reading, as the
// seconds passed since it became active. Written for the 10-day G7 (plus 12 hours of grace), not for the 15-day one.
(:background, :withHistory)
class ScoutSession {
    static const KEY = "g7SensorStart";
    static const LIFE_S = 864000;
    static const GRACE_S = 43200;
    static const SAME_S = 120;    // less than 2 minutes apart it is the same start: nothing to write

    static function start() {
        var saved = null;
        try { saved = Application.Storage.getValue(KEY); } catch (e) { saved = null; }
        return saved instanceof Lang.Number && saved > 0 ? saved : null;
    }

    static function note(clockSeconds, now) {
        if (clockSeconds < 0 || clockSeconds > 2 * LIFE_S) { return; }
        var begin = now - clockSeconds;
        var known = start();
        if (known != null && (known - begin).abs() < SAME_S) { return; }
        try { Application.Storage.setValue(KEY, begin); } catch (e) { }
    }

    static function clear() {
        try { Application.Storage.deleteValue(KEY); } catch (e) { }
    }
}

// The sensor page: start, end, last useful moment, and how long is left.
(:withHistory)
class ScoutSensorPage {
    static const DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
    static const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

    static function when(epoch) {
        var t = Gregorian.info(new Time.Moment(epoch), Time.FORMAT_SHORT);
        return DAYS[t.day_of_week - 1] + " " + t.day + " " + MONTHS[t.month - 1] + " " + t.hour.format("%02d") + ":" + t.min.format("%02d");
    }

    static function length(seconds) {
        var minutes = (seconds + 59) / 60;
        if (minutes >= 1440) { return minutes / 1440 + " d " + minutes % 1440 / 60 + " h"; }
        return minutes >= 60 ? minutes / 60 + " h " + minutes % 60 + " min" : minutes + " min";
    }

    static function left(begin, now) {
        var end = begin + ScoutSession.LIFE_S;
        if (now < end) { return length(end - now) + " left"; }
        var last = end + ScoutSession.GRACE_S;
        return now < last ? "grace " + length(last - now) : "ended";
    }

    // For the home page, from the last day on: how long is left. Empty before that, or while the dates are not known.
    static function warning(begin, now) {
        if (begin == null) { return ""; }
        var end = begin + ScoutSession.LIFE_S;
        if (now < end - 86400) { return ""; }
        if (now < end) { return "sensor ends in " + short(end - now); }
        var last = end + ScoutSession.GRACE_S;
        return now < last ? "ended, " + short(last - now) + " of grace" : "sensor ended";
    }

    static function short(seconds) {
        return seconds >= 3600 ? seconds / 3600 + " h" : (seconds + 59) / 60 + " min";
    }

    static function menuText(begin) {
        return begin == null ? "dates not known yet" : "ends " + when(begin + ScoutSession.LIFE_S);
    }

    static function draw(dc, w, h, now) {
        var middle = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.drawText(w / 2, h * 0.13, Graphics.FONT_SMALL, "Sensor", middle);
        var begin = ScoutSession.start();
        if (begin == null) {
            dc.drawText(w / 2, h * 0.45, Graphics.FONT_TINY, "Dates not known yet", middle);
            dc.drawText(w / 2, h * 0.57, Graphics.FONT_XTINY, "Wait for the first reading", middle);
            return;
        }
        var end = begin + ScoutSession.LIFE_S;
        if (now >= end - 86400) { dc.setColor(0xFFFF00, Graphics.COLOR_TRANSPARENT); }
        dc.drawText(w / 2, h * 0.26, Graphics.FONT_TINY, left(begin, now), middle);
        row(dc, w, h * 0.42, "start", begin);
        row(dc, w, h * 0.55, "end", end);
        row(dc, w, h * 0.68, "last", end + ScoutSession.GRACE_S);
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.81, Graphics.FONT_XTINY, "last = 12 h grace", middle);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    }

    static function row(dc, w, y, label, epoch) {
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w * 0.07, y, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var text = when(epoch);
        var font = dc.getTextWidthInPixels(text, Graphics.FONT_TINY) <= w * 0.68 ? Graphics.FONT_TINY : Graphics.FONT_XTINY;
        dc.drawText(w * 0.94, y, font, text, Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
