using Toybox.Application.Storage;
using Toybox.Background;
using Toybox.Complications;
using Toybox.Lang;
using Toybox.System;
using Toybox.Time;

// La glicemia arriva da G7 Scout, senza Bluetooth: G7 Scout la pubblica per i quadranti ("complicazioni").
// La parte visibile di un campo dati non puo' leggerle, il suo servizio in sottofondo si'.
// Il giro continua anche ad attivita' chiusa: cosi' il numero e' gia' pronto quando se ne apre una.

// Quello che pubblica G7 Scout: "CGM" = "167 n" (valore, spazio, tendenza) e "CGM Age" = ora della misura
// in secondi dal 1970. Senza lettura buona: "---" e "-1".
(:background)
class Source {
    static const NO_NUMBER = -1;
    static const NOT_FOUND = -2;
    static const FAILED = -3;

    // [valore oppure uno dei tre codici, ora della misura, tendenza 0-5]
    static function read() {
        var value = NOT_FOUND;
        var measured = 0;
        var trend = 0;
        try {
            var list = Complications.getComplications();
            for (var c = list.next(); c != null; c = list.next()) {
                // Solo i dati delle app Connect IQ, non quelli di Garmin.
                if (c.complicationId.getType() != Complications.COMPLICATION_TYPE_INVALID) { continue; }
                if ("CGM".equals(c.shortLabel)) {
                    value = number(c.value);
                    trend = trendOf(c.value);
                }
                if ("CGM Age".equals(c.shortLabel)) { measured = number(c.value); }
            }
        } catch (e) {
            return [FAILED, 0, 0];
        }
        if (value > 0 && measured <= 0) { value = NO_NUMBER; } // senza ora non si sa se e' vecchio
        return [value, measured, trend];
    }

    // "167 n" -> 167; qualunque altra cosa -> -1
    static function number(text) {
        if (!(text instanceof Lang.String)) { return NO_NUMBER; }
        var space = text.find(" ");
        var n = (space == null ? text : text.substring(0, space)).toNumber();
        return n == null || n <= 0 ? NO_NUMBER : n;
    }

    // Lettera dopo lo spazio: D d n r R -> 1 2 3 4 5; 0 = non si sa
    static function trendOf(text) {
        if (!(text instanceof Lang.String)) { return 0; }
        var space = text.find(" ");
        if (space == null || text.length() != space + 2) { return 0; }
        var at = "DdnrR".find(text.substring(space + 1, space + 2));
        return at == null ? 0 : at + 1;
    }
}

// Quando svegliare il servizio. Un risveglio per volta: lo prenota il servizio stesso, e il campo quando e' aperto.
(:background)
class Giro {
    static const PERIOD_S = 300;     // Garmin non ne concede di piu' ravvicinati
    static const AFTER_S = 22;       // G7 Scout finisce di leggere entro 17 s dalla misura (231 letture su 231)
    static const SLOP_S = 60;        // ritardo ammesso prima di rimettersi in passo
    static const STEP_S = 75;        // ci si rimette in passo a scatti: un numero nuovo al massimo ogni 6 minuti e un quarto
    static const CLEAR_S = 42;       // mai mentre legge G7 Scout: da 20 s prima a 22 s dopo la misura
    static const UNUSED_S = 1209600; // campo mai aperto da 14 giorni: il giro si ferma da solo
    static const OPENED = "u";       // ultima volta che il campo e' stato aperto
    static const COUNT = "c";        // risvegli da allora

    // Senza un numero valido: appena si puo'. Con un numero valido: poco dopo la prossima lettura di G7 Scout.
    static function next(now, before, measured, fresh) {
        var from = now + 1;
        if (before != null && before <= now && before + PERIOD_S > from) { from = before + PERIOD_S; }
        if (!fresh || measured <= 0) { return from; }
        var first = measured + PERIOD_S + AFTER_S; // prima di qui ci sarebbe ancora la lettura gia' mostrata
        if (from <= first) { return first; }
        var off = (from - first) % PERIOD_S;
        if (off <= SLOP_S) { return from; } // appena dopo una lettura va bene cosi'
        var left = PERIOD_S - off;
        if (left <= STEP_S) { return from + left; }
        return from + (left - STEP_S < CLEAR_S ? left - CLEAR_S : STEP_S);
    }

    // Prenota il prossimo risveglio; restituisce l'ora, oppure 0 se Garmin non lo accetta.
    static function arm(now) {
        var before = null;
        var booked = null;
        try { before = Background.getLastTemporalEventTime(); } catch (e) { before = null; }
        var at = next(now, before == null ? null : before.value(), Reading.measured, Reading.current() != null);
        try { booked = Background.getTemporalEventRegisteredTime(); } catch (e) { booked = null; }
        if (booked instanceof Time.Moment && booked.value() == at) { return at; }
        try {
            Background.registerForTemporalEvent(new Time.Moment(at));
        } catch (e) {
            return 0;
        }
        return at;
    }

    static function inUse(now) {
        var opened = Storage.getValue(OPENED);
        return !(opened instanceof Lang.Number) || now - opened < UNUSED_S;
    }

    static function opened(now) {
        Storage.setValue(OPENED, now);
        Storage.setValue(COUNT, 0);
    }

    static function count() {
        var n = Storage.getValue(COUNT);
        return n instanceof Lang.Number ? n : 0;
    }
}

// Lato visibile: segue le risposte del servizio mentre il campo e' sullo schermo.
class Ponte {
    static const ANSWER_S = 75;

    var ticks = 0;
    var dueAt = 0;       // risveglio prenotato, 0 = nessuno
    var retryAt = 0;
    var misses = 0;
    var last = 0;        // ultima risposta: 1 = numero, sotto zero = codice, 0 = ancora niente

    function initialize() { }

    // Che cosa scrivere quando non c'e' nessun numero, nemmeno vecchio.
    function word() {
        if (last != 0) { return "apri G7"; }
        return misses < 2 ? "attendo" : "--";
    }

    // ---- una volta al secondo
    function second() {
        ticks += 1;
        if (ticks < 3 || CampoService.quiet()) { return; }
        var now = Time.now().value();
        if (dueAt == 0) {
            if (now >= retryAt) { arm(now); }
        } else if (now - dueAt > ANSWER_S) {
            dueAt = 0;
            misses += 1;
            CampoLog.line("nessuna risposta " + misses);
        }
    }

    function arm(now) {
        dueAt = Giro.arm(now);
        if (dueAt == 0) {
            CampoLog.line("risveglio rifiutato");
            retryAt = now + 20;
        }
    }

    // Attivita' chiusa: il giro resta prenotato, cosi' la prossima volta il numero c'e' subito.
    function close() {
        if (dueAt == 0 && !CampoService.quiet()) { Giro.arm(Time.now().value()); }
        CampoLog.line("chiuso");
    }

    // ---- risposta del servizio
    function onResult(data) {
        dueAt = 0;
        if (!(data instanceof Lang.Array) || data.size() < 3) { return; }
        misses = 0;
        if (data[0] <= 0) {
            last = data[0];
            CampoLog.line(last == Source.NO_NUMBER ? "G7 Scout senza numero" : (last == Source.NOT_FOUND ? "G7 Scout non trovata" : "lettura fallita"));
            return;
        }
        last = 1;
        var age = Time.now().value() - data[1];
        CampoLog.line((Reading.take(data) ? "nuovo" : "gia' visto") + ", misura di " + age + " s fa");
    }
}

(:background)
class CampoService extends System.ServiceDelegate {
    static const QUIET_MS = 120000; // nei primi 2 minuti dall'accensione non si chiede niente

    function initialize() { ServiceDelegate.initialize(); }

    static function quiet() {
        var up = System.getTimer();
        return up >= 0 && up < QUIET_MS;
    }

    function onTemporalEvent() { Background.exit(turn()); }

    // Prima si prenota il prossimo giro, poi si legge: se la lettura va storta il giro continua.
    static function turn() {
        var now = Time.now().value();
        Reading.load();
        if (!Giro.inUse(now)) { return null; }
        Storage.setValue(Giro.COUNT, Giro.count() + 1);
        Giro.arm(now);
        if (quiet()) { return null; }
        var data = Source.read();
        if (Reading.take(data)) { Giro.arm(now); } // misura nuova: si va in passo con lei
        return data;
    }
}
