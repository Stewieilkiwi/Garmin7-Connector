using Toybox.Application.Storage;
using Toybox.Background;
using Toybox.Complications;
using Toybox.Lang;
using Toybox.System;
using Toybox.Time;

// Il numero lo legge dal sensore solo G7 Scout, ad app chiusa, e lo pubblica come fa per il quadrante.
// Garmin non lascia leggere quei dati alla parte visibile di un campo, ma al suo servizio si': il servizio
// si sveglia dopo ogni lettura, prende il numero e lo passa al campo. Qui il Bluetooth non si usa mai.
(:background)
class CampoService extends System.ServiceDelegate {
    static const QUIET_MS = 120000; // nei primi 2 minuti dall'accensione non si chiede niente

    function initialize() { ServiceDelegate.initialize(); }

    static function quiet() {
        var up = System.getTimer();
        return up >= 0 && up < QUIET_MS;
    }

    function onTemporalEvent() {
        if (quiet()) {
            Background.exit(null);
            return;
        }
        Background.exit(Source.read());
    }
}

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

// Decide quando svegliare il servizio. Un risveglio per volta, solo con il campo sullo schermo.
class Ponte {
    static const PERIOD_S = 300;  // Garmin non ne concede di piu' ravvicinati
    static const AFTER_S = 30;    // G7 Scout finisce di leggere entro 16 s dalla misura
    static const SLOP_S = 60;     // ritardo ammesso prima di rimettersi in passo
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
        var before = null;
        try { before = Background.getLastTemporalEventTime(); } catch (e) { before = null; }
        var at = next(now, before == null ? null : before.value(), Reading.measured, Reading.current() != null);
        try {
            Background.registerForTemporalEvent(new Time.Moment(at));
            dueAt = at;
        } catch (e) {
            CampoLog.line("risveglio rifiutato");
            retryAt = now + 20;
        }
    }

    // Senza un numero valido: appena si puo'. Con un numero valido: poco dopo la prossima lettura di G7 Scout.
    static function next(now, before, measured, fresh) {
        var from = now + 1;
        if (before != null && before <= now && before + PERIOD_S > from) { from = before + PERIOD_S; }
        if (!fresh || measured <= 0) { return from; }
        var first = measured + PERIOD_S + AFTER_S; // prima di qui ci sarebbe ancora la lettura gia' mostrata
        if (from <= first) { return first; }
        var off = (from - first) % PERIOD_S;
        return off <= SLOP_S ? from : from + PERIOD_S - off; // appena dopo una lettura va bene cosi'
    }

    function close() {
        dueAt = 0;
        try { Background.deleteTemporalEvent(); } catch (e) { }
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
        var isNew = data[1] > Reading.measured && age >= -120;
        CampoLog.line((isNew ? "nuovo" : "gia' visto") + ", misura di " + age + " s fa");
        if (isNew) { Reading.record(data[0], data[1], data[2]); }
    }
}
