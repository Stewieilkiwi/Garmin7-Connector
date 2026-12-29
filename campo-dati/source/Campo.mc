using Toybox.Application;
using Toybox.Application.Storage;
using Toybox.FitContributor;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Math;
using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.WatchUi;

// Campo dati "G7 Glicemia" per le attivita' Garmin: verde sotto la soglia bassa, bianco nella norma,
// giallo sopra la soglia alta, scritta nera.
// Il campo e il suo servizio non usano MAI il Bluetooth: il numero arriva da G7 Scout (Ponte.mc).
(:background)
class CampoApp extends Application.AppBase {
    var view = null;

    function initialize() { AppBase.initialize(); }
    function getServiceDelegate() { return [ new CampoService() ]; }

    function getInitialView() {
        view = new CampoView();
        return [ view ];
    }

    function getSettingsView() { return [ new LimitsMenu(), new LimitsDelegate() ]; }

    // Risposta del servizio. La stessa classe vive anche nel servizio, dove view e' sempre null.
    function onBackgroundData(data) {
        if (view != null) { view.bridge.onResult(data); }
    }

    // Attivita' chiusa: il giro continua, senza Bluetooth, per avere il numero pronto la prossima volta.
    function onStop(state) {
        if (view != null) { view.bridge.close(); }
    }
}

// ---- soglie, modificabili dall'orologio
class Limits {
    static const LOW = "low";
    static const HIGH = "high";

    static function get(key) {
        var saved = Storage.getValue(key);
        return saved instanceof Lang.Number ? saved : (LOW.equals(key) ? 80 : 180);
    }

    static function color(value, low, high) {
        return value < low ? 0x00FF00 : (value > high ? 0xFFFF00 : 0xFFFFFF);
    }
}

class LimitsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({ :title => "Soglie mg/dL" });
        addItem(new WatchUi.MenuItem("Verde sotto", "" + Limits.get(Limits.LOW), Limits.LOW, null));
        addItem(new WatchUi.MenuItem("Giallo sopra", "" + Limits.get(Limits.HIGH), Limits.HIGH, null));
    }
}

class LimitsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() { Menu2InputDelegate.initialize(); }

    function onSelect(item) {
        var isLow = Limits.LOW.equals(item.getId());
        var menu = new WatchUi.Menu2({ :title => item.getLabel() });
        var from = isLow ? 60 : 140;
        var to = isLow ? 100 : 250;
        var step = isLow ? 5 : 10;
        for (var v = from; v <= to; v += step) { menu.addItem(new WatchUi.MenuItem("" + v, null, v, null)); }
        menu.setFocus((Limits.get(item.getId()) - from) / step);
        WatchUi.pushView(menu, new ValueDelegate(item), WatchUi.SLIDE_LEFT);
    }
}

class ValueDelegate extends WatchUi.Menu2InputDelegate {
    var parent;
    function initialize(item) {
        Menu2InputDelegate.initialize();
        parent = item;
    }

    function onSelect(item) {
        Storage.setValue(parent.getId(), item.getId());
        parent.setSubLabel("" + item.getId());
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

// ---- ultima lettura, in comune fra campo e servizio (memoria dell'orologio).
// L'ora resta anche quando il numero e' scaduto: dice quando trasmette il sensore.
(:background)
class Reading {
    static const MAX_AGE_S = 900;
    static const OLD_MAX_S = 3600; // fino a un'ora il numero resta, ma segnato come vecchio
    static const VALUE = "v";
    static const MEASURED = "m";
    static const TREND = "d";
    static const PREVIOUS = "p"; // la lettura prima di questa: da li' parte la linea del grafico
    static var value = -1;
    static var measured = 0;
    static var previous = -1;
    static var trend = 0;    // 0 = non si sa, 1 scende veloce, 2 scende, 3 stabile, 4 sale, 5 sale veloce

    // Una lettura dell'attivita' precedente vale ancora, se non ha piu' di 15 minuti.
    static function load() {
        var v = Storage.getValue(VALUE);
        var m = Storage.getValue(MEASURED);
        if (v instanceof Lang.Number) { value = v; }
        if (m instanceof Lang.Number) { measured = m; }
        var d = Storage.getValue(TREND);
        trend = d instanceof Lang.Number ? d : 0;
        var p = Storage.getValue(PREVIOUS);
        previous = p instanceof Lang.Number && p > 0 ? p : value;
    }

    static function record(newValue, at, newTrend) {
        previous = value > 0 && at > measured && at - measured <= MAX_AGE_S ? value : newValue;
        Storage.setValue(PREVIOUS, previous);
        value = newValue;
        trend = newTrend;
        Storage.setValue(TREND, trend);
        measured = at;
        Storage.setValue(VALUE, value);
        Storage.setValue(MEASURED, measured);
    }

    // Tiene la risposta del servizio solo se e' una misura piu' nuova, e non dal futuro.
    static function take(data) {
        if (data[0] <= 0 || data[1] <= measured || data[1] - Time.now().value() > 120) { return false; }
        record(data[0], data[1], data[2]);
        return true;
    }

    static function current() {
        var age = Time.now().value() - measured;
        return value > 0 && age >= -120 && age <= MAX_AGE_S ? value : null;
    }

    // Minuti dell'ultimo numero quando e' scaduto; null se e' ancora buono o se e' troppo vecchio.
    static function oldMinutes() {
        var age = Time.now().value() - measured;
        return value > 0 && age > MAX_AGE_S && age <= OLD_MAX_S ? age / 60 : null;
    }
}

// ---- quello che finisce nel grafico di Garmin Connect.
// Il sensore misura ogni 5 minuti: ripetere un numero fino al successivo disegna gli scalini.
// Qui si va da una misura all'altra in linea retta. Il file si scrive durante l'attivita', quando la misura dopo
// non si conosce ancora: per questo la linea e' indietro di circa 5 minuti. Il numero sullo schermo resta quello vero.
class Linea {
    static const PACE_S = 300;
    static const ARRIVE_S = 24; // dalla misura a quando arriva al campo
    var seen = 0;               // ora della misura verso cui si va, 0 = nessuna
    var from = 0;
    var to = 0;
    var since = 0;
    var drawn = null;

    static function noData() { return [0xFF, 0xFF, 0xFF, 0xFF]b.decodeNumber(Lang.NUMBER_FORMAT_FLOAT, { :offset => 0, :endianness => Lang.ENDIAN_LITTLE }); }

    // Valore da salvare adesso; null se non c'e' una misura valida.
    function next(now) {
        var value = Reading.current();
        if (value == null) {
            seen = 0;
            return null;
        }
        if (Reading.measured != seen) {
            // Appena aperto ci si mette dove la linea sarebbe gia' arrivata; poi si riparte sempre da dov'e'.
            from = seen == 0 ? Reading.previous : drawn;
            since = seen == 0 ? Reading.measured + ARRIVE_S : now;
            to = value;
            seen = Reading.measured;
        }
        var part = (now - since) / PACE_S.toFloat();
        if (part < 0) { part = 0.0; }
        if (part > 1) { part = 1.0; }
        drawn = from + (to - from) * part;
        return drawn;
    }
}

// ---- registro: mai la glicemia
class CampoLog {
    static function line(text) {
        var t = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        System.println(t.hour.format("%02d") + t.min.format("%02d") + t.sec.format("%02d") + " " + text);
    }
}

class CampoView extends WatchUi.DataField {
    static const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    var low;
    var high;
    var bridge;
    var saved = null; // la glicemia dentro il file dell'attivita'
    var line;
    var none;         // "nessun dato" per Garmin: quattro byte 255

    function initialize() {
        DataField.initialize();
        low = Limits.get(Limits.LOW);
        high = Limits.get(Limits.HIGH);
        Reading.load();
        bridge = new Ponte();
        line = new Linea();
        none = Linea.noData();
        var now = Time.now().value();
        CampoLog.line("aperto, risvegli da solo " + Giro.count() + ", misura di " + (Reading.measured > 0 ? now - Reading.measured : -1) + " s fa");
        Giro.opened(now);
        try {
            saved = createField("glicemia", 0, FitContributor.DATA_TYPE_FLOAT,
                { :mesgType => FitContributor.MESG_TYPE_RECORD, :units => "mg/dL" });
        } catch (e) {
            CampoLog.line("glicemia non salvabile nell'attivita'");
        }
        // Avanzi della versione che leggeva il sensore da sola, chiave compresa.
        var before = ["k", "n", "t", "s"];
        for (var i = 0; i < before.size(); i += 1) { Storage.deleteValue(before[i]); }
    }

    // Garmin lo chiama una volta al secondo.
    function compute(info) {
        bridge.second();
        if (saved != null) {
            var point = line.next(Time.now().value());
            saved.setData(point == null ? none : point); // un numero vecchio non finisce nell'attivita'
        }
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        // Vicino al bordo tondo la scritta si sposta verso il centro dello schermo.
        var edge = getObscurityFlags();
        var x = w / 2;
        if ((edge & OBSCURE_LEFT) != 0 && (edge & OBSCURE_RIGHT) == 0) { x += w * 0.06; }
        if ((edge & OBSCURE_RIGHT) != 0 && (edge & OBSCURE_LEFT) == 0) { x -= w * 0.06; }
        var side = 0;
        if ((edge & OBSCURE_TOP) != 0 && (edge & OBSCURE_BOTTOM) == 0) { side = 1; }
        if ((edge & OBSCURE_BOTTOM) != 0 && (edge & OBSCURE_TOP) == 0) { side = -1; }

        var value = Reading.current();
        var old = value == null ? Reading.oldMinutes() : null;
        if (value == null && old == null) {
            var text = bridge.word();
            dc.setColor(Graphics.COLOR_BLACK, 0xFFFFFF);
            dc.clear();
            dc.drawText(x, h * (0.5 + 0.08 * side), wordFont(dc, text, w * 0.80, h * 0.80), text, CENTER);
            return;
        }
        // Numero vecchio: mai colorato, grigio e barrato, con i minuti. Non si confonde con uno buono.
        var ink = old == null ? Graphics.COLOR_BLACK : 0x555555;
        dc.setColor(ink, old == null ? Limits.color(value, low, high) : 0xFFFFFF);
        dc.clear();
        dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
        var number = "" + (old == null ? value : Reading.value);
        var room = most(16, h * 0.27);
        var gap = most(5, h * 0.055);
        var place = numberPlace(dc, number, w, h, gap + room, side);
        var cap = place[1];
        var top = place[2];
        var wide = dc.getTextWidthInPixels(number, place[0]);
        var below = top + cap + gap + room / 2;
        dc.drawText(x, top + cap / 2, place[0], number, CENTER);
        if (old == null) {
            if (Reading.trend > 0) { Freccia.draw(dc, x, below, most(wide, 60), room, Reading.trend - 3, most(5, cap * 0.11)); }
            return;
        }
        dc.setPenWidth(3);
        dc.drawLine(x - wide / 2 - 5, top + cap / 2, x + wide / 2 + 5, top + cap / 2);
        dc.setPenWidth(1);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, below, Graphics.FONT_XTINY, old + " min fa", CENTER);
    }

    function most(a, b) { return a > b ? a : b; }

    // Il numero piu' grande che ci sta con la freccia sotto: [carattere, altezza delle cifre, dove comincia].
    // Le cifre sono alte 0,45 del carattere e stanno a meta'.
    function numberPlace(dc, text, w, h, under, side) {
        var fonts = [Graphics.FONT_NUMBER_THAI_HOT, Graphics.FONT_NUMBER_HOT, Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD];
        var cap = 0;
        var top = 0;
        for (var i = 0; i < fonts.size(); i += 1) {
            cap = dc.getFontHeight(fonts[i]) * 0.45;
            top = (h - cap - under) / 2;
            if (side > 0) { top += top * 0.6; }
            if (side < 0) { top -= top * 0.6; }
            var wide = dc.getTextWidthInPixels(text, fonts[i]);
            if (cap + under <= h * 0.92 && wide <= w * 0.80 && (side <= 0 || w < 200 || wide <= chord(w, top))) { return [fonts[i], cap, top]; }
        }
        return [fonts[fonts.size() - 1], cap, top];
    }

    // Quanto e' largo lo schermo tondo a questa distanza dall'alto, con un po' di margine.
    function chord(w, y) {
        var r = w / 2.0;
        var d = r - y;
        return d >= r ? 0 : 2 * Math.sqrt(r * r - d * d) - 6;
    }

    function wordFont(dc, text, width, height) {
        var fonts = [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY];
        for (var i = 0; i < fonts.size(); i += 1) {
            if (dc.getTextWidthInPixels(text, fonts[i]) <= width && dc.getFontHeight(fonts[i]) <= height) { return fonts[i]; }
        }
        return Graphics.FONT_XTINY;
    }
}
