using Toybox.ActivityMonitor;
using Toybox.Application;
using Toybox.Complications;
using Toybox.Graphics;
using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.WatchUi;

// Quadrante per il Vivoactive 5: ore sopra i minuti, data a sinistra, cerchi a destra, petali di sfondo, glicemia di G7 Scout.
// Le posizioni sono in parti dello schermo (0.5 = a meta').
class Look {
    static const STYLE = 2;            // 0 = tre cerchi e glicemia in basso; 1 = glicemia al posto delle calorie; 2 = quattro cerchi
    static const TIME_X = 0.475;
    static const HOUR_Y = 0.345;
    static const MIN_Y = 0.575;
    static const DATE_AT = [0.168, 0.46];
    static const RINGS = [[0.755, 0.245], [0.855, 0.46], [0.775, 0.675]];
    static const RING_R = 0.092;
    static const BIG_AT = [0.755, 0.71];
    static const BIG_R = 0.135;
    static const GLUCOSE_AT = [0.475, 0.815];
    // Stile 2: i cerchi seguono il bordo e l'ora sta un poco piu' in basso, al centro.
    static const RINGS4 = [[0.730, 0.216], [0.849, 0.393], [0.849, 0.607], [0.730, 0.784]];   // l'ultimo e' la glicemia
    static const DOWN4 = 0.04;

    static function rings() { return STYLE == 2 ? RINGS4 : RINGS; }
    static function big() { return STYLE == 2 ? RINGS4[3] : BIG_AT; }
    static function down() { return STYLE == 2 ? DOWN4 : 0; }
}

class FaceApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function getInitialView() { return [ new FaceView(), new FaceDelegate() ]; }
}

// Tenendo premuto un cerchio si apre la sua schermata; la data apre il calendario, la glicemia apre G7 Scout.
class FaceDelegate extends WatchUi.WatchFaceDelegate {
    function initialize() { WatchFaceDelegate.initialize(); }

    function onPress(event) {
        var target = targetAt(event.getCoordinates());
        if (target == null) { return false; }
        try { Complications.exitTo(target); } catch (e) { return false; }
        return true;
    }

    // Vince il punto piu' vicino al dito, se e' abbastanza vicino.
    function targetAt(at) {
        var size = System.getDeviceSettings();
        var rings = Look.rings();
        var places = [rings[0], rings[1], rings[2], Look.STYLE == 0 ? Look.GLUCOSE_AT : Look.big(), [Look.DATE_AT[0], Look.DATE_AT[1] + Look.down()]];
        var best = -1;
        var nearest = 0.13 * 0.13;
        for (var i = 0; i < places.size(); i++) {
            if (Look.STYLE == 1 && i == 2) { continue; }
            var x = at[0].toFloat() / size.screenWidth - places[i][0];
            var y = at[1].toFloat() / size.screenHeight - places[i][1];
            var far = x * x + y * y;
            if (far < nearest) { nearest = far; best = i; }
        }
        if (best == 0) { return new Complications.Id(Complications.COMPLICATION_TYPE_INTENSITY_MINUTES); }
        if (best == 1) { return new Complications.Id(Complications.COMPLICATION_TYPE_STEPS); }
        if (best == 2) { return new Complications.Id(Complications.COMPLICATION_TYPE_CALORIES); }
        if (best == 3) { return Glucose.id; }
        if (best == 4) { return new Complications.Id(Complications.COMPLICATION_TYPE_CALENDAR_EVENTS); }
        return null;
    }
}

class FaceView extends WatchUi.WatchFace {
    static const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    static const DAYS = ["Dom", "Lun", "Mar", "Mer", "Gio", "Ven", "Sab"];
    var background = null;
    var icons = [];
    var asleep = false;
    var guarded = false;

    function initialize() {
        WatchFace.initialize();
        var settings = System.getDeviceSettings();
        guarded = (settings has :requiresBurnInProtection) && settings.requiresBurnInProtection;
    }

    function onLayout(dc) {
        background = WatchUi.loadResource(Rez.Drawables.Petals);
        icons = [WatchUi.loadResource(Rez.Drawables.Minutes), WatchUi.loadResource(Rez.Drawables.Steps), WatchUi.loadResource(Rez.Drawables.Flame)];
    }

    function onEnterSleep() { asleep = true; WatchUi.requestUpdate(); }
    function onExitSleep() { asleep = false; WatchUi.requestUpdate(); }

    function onUpdate(dc) {
        Glucose.refresh();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        if (asleep && guarded) { drawQuiet(dc); return; }
        if (background != null) { dc.drawBitmap(0, 0, background); }
        var w = dc.getWidth();
        var h = dc.getHeight();
        var clock = System.getClockTime();
        write(dc, Look.TIME_X * w, (Look.HOUR_Y + Look.down()) * h, Graphics.FONT_NUMBER_HOT, hours(clock));
        write(dc, Look.TIME_X * w, (Look.MIN_Y + Look.down()) * h, Graphics.FONT_NUMBER_HOT, clock.min.format("%02d"));
        write(dc, Look.DATE_AT[0] * w, (Look.DATE_AT[1] + Look.down()) * h, Graphics.FONT_TINY, today());
        drawRings(dc, w, h);
        if (Look.STYLE == 0) { drawBelow(dc, w, h); }
        if (Look.STYLE == 1) { drawBig(dc, w, h); }
        if (Look.STYLE == 2) { drawFourth(dc, w, h); }
    }

    // Schermo a riposo: solo ora e glicemia, sottili e grigie, spostate un poco ogni minuto per non segnare lo schermo.
    function drawQuiet(dc) {
        var clock = System.getClockTime();
        var x = dc.getWidth() / 2 + (clock.min % 5 - 2) * 8;
        var y = dc.getHeight() / 2 + (clock.min % 7 - 3) * 6;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - dc.getHeight() * 0.06, Graphics.FONT_NUMBER_MILD, hours(clock) + ":" + clock.min.format("%02d"), CENTER);
        dc.drawText(x, y + dc.getHeight() * 0.12, Graphics.FONT_SMALL, Glucose.text(), CENTER);
    }

    // 12 o 24 ore: segue l'impostazione dell'orologio.
    function hours(clock) {
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) { hour = hour % 12 == 0 ? 12 : hour % 12; }
        return hour.format("%02d");
    }

    function today() {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return DAYS[now.day_of_week - 1] + " " + now.day;
    }

    function drawRings(dc, w, h) {
        var info = ActivityMonitor.getInfo();
        var week = info.activeMinutesWeek == null ? null : info.activeMinutesWeek.total;
        ring(dc, w, h, 0, week, info.activeMinutesWeekGoal);
        ring(dc, w, h, 1, info.steps, info.stepGoal);
        if (Look.STYLE != 1) { ring(dc, w, h, 2, info.calories, null); }
    }

    // Un cerchio: quanto e' pieno dice quanto manca all'obiettivo; senza obiettivo e' intero.
    function ring(dc, w, h, i, value, goal) {
        var x = (Look.rings()[i][0] * w).toNumber();
        var y = (Look.rings()[i][1] * h).toNumber();
        var part = 1.0;
        if (goal != null && goal > 0) { part = value == null ? 0.0 : value.toFloat() / goal; }
        circle(dc, x, y, (Look.RING_R * w).toNumber(), part, 5);
        var icon = icons[i];
        dc.drawBitmap(x - icon.getWidth() / 2, y - icon.getHeight() - 1, icon);
        write(dc, x, y + h * 0.034, Graphics.FONT_XTINY, short(value));
    }

    function circle(dc, x, y, r, part, pen) {
        dc.setColor(0x101820, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, r);
        dc.setPenWidth(pen);
        dc.setColor(0x5A6A78, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(x, y, r);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (part >= 1) {
            dc.drawCircle(x, y, r);
        } else if (part >= 0.01) {
            dc.drawArc(x, y, r, Graphics.ARC_CLOCKWISE, 90, 90 - (360 * part).toNumber());
        }
        dc.setPenWidth(1);
    }

    // 12500 non ci sta nel cerchio: 12,5k
    function short(value) {
        if (value == null) { return "--"; }
        return value < 10000 ? "" + value : (value / 1000) + "," + (value % 1000 / 100) + "k";
    }

    // Glicemia in basso, con la freccia di fianco.
    function drawBelow(dc, w, h) {
        var x = Look.GLUCOSE_AT[0] * w;
        var y = Look.GLUCOSE_AT[1] * h;
        var trend = Glucose.trend();
        write(dc, trend == null ? x : x - w * 0.065, y, Graphics.FONT_NUMBER_MILD, Glucose.text());
        if (trend != null) { arrow(dc, x + w * 0.125, y, w / 10, w / 11, trend); }
    }

    // Glicemia in un cerchio uguale agli altri: la freccia al posto dell'icona, il numero sotto.
    function drawFourth(dc, w, h) {
        var x = (Look.big()[0] * w).toNumber();
        var y = (Look.big()[1] * h).toNumber();
        circle(dc, x, y, (Look.RING_R * w).toNumber(), 1.0, 5);
        var trend = Glucose.trend();
        if (trend != null) { arrow(dc, x, y - h * 0.034, w / 13, w / 17, trend); }
        write(dc, x, trend == null ? y : y + h * 0.034, Graphics.FONT_XTINY, Glucose.text());
    }

    // Glicemia in un cerchio piu' grande, con la freccia sotto il numero.
    function drawBig(dc, w, h) {
        var x = (Look.big()[0] * w).toNumber();
        var y = (Look.big()[1] * h).toNumber();
        circle(dc, x, y, (Look.BIG_R * w).toNumber(), 1.0, 5);
        var trend = Glucose.trend();
        write(dc, x, trend == null ? y : y - h * 0.02, Graphics.FONT_MEDIUM, Glucose.text());
        if (trend != null) { arrow(dc, x, y + h * 0.07, w / 11, w / 16, trend); }
    }

    function arrow(dc, x, y, width, room, trend) {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        Freccia.draw(dc, x.toNumber() + 2, y.toNumber() + 2, width, room, trend, 6, 9);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        Freccia.draw(dc, x.toNumber(), y.toNumber(), width, room, trend, 4, 9);
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
    }

    // Testo bianco con un'ombra, per leggerlo bene sopra i petali.
    function write(dc, x, y, font, text) {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 2, y + 2, font, text, CENTER);
        dc.drawText(x - 1, y + 1, font, text, CENTER);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, CENTER);
    }
}
