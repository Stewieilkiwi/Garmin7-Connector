using Toybox.Complications;
using Toybox.Lang;
using Toybox.System;
using Toybox.Time;

// Glicemia pubblicata dall'app G7 Scout. Questo file non cambia quando si modifica l'aspetto.
// G7 Scout pubblica due testi: "CGM" = "167 n" (valore, spazio, lettera della tendenza)
// e "CGM Age" = ora della lettura in secondi dal 1970. Senza lettura: "---" e "-1".
class Glucose {
    static const MAX_AGE_S = 900;     // dopo 15 minuti il numero si toglie
    static const QUIET_MS = 120000;   // nei primi 2 minuti dall'accensione non si chiede niente
    static const EVERY_MS = 50000;    // poi si chiede al massimo una volta per ogni minuto
    static var value = -1;
    static var measured = 0;
    static var letter = "";           // tendenza: D d n r R, vuota se non si sa
    static var id = null;             // serve per aprire G7 Scout
    static var askedMs = -60000;

    static function refresh() {
        var up = System.getTimer();
        if ((up >= 0 && up < QUIET_MS) || (up - askedMs >= 0 && up - askedMs < EVERY_MS)) { return; }
        askedMs = up;
        var newValue = -1;
        var newMeasured = 0;
        var newLetter = "";
        var newId = null;
        try {
            var list = Complications.getComplications();
            for (var c = list.next(); c != null; c = list.next()) {
                // Solo i dati delle app Connect IQ, non quelli di Garmin.
                if (c.complicationId.getType() != Complications.COMPLICATION_TYPE_INVALID) { continue; }
                if ("CGM".equals(c.shortLabel)) {
                    newValue = firstNumber(c.value);
                    newLetter = lastLetter(c.value);
                    newId = c.complicationId;
                }
                if ("CGM Age".equals(c.shortLabel)) { newMeasured = firstNumber(c.value); }
            }
        } catch (e) {
            newValue = -1;
        }
        value = newValue;
        measured = newMeasured;
        letter = newLetter;
        id = newId;
    }

    // "167 n" -> 167; qualunque altra cosa -> -1
    static function firstNumber(text) {
        if (!(text instanceof Lang.String)) { return -1; }
        var space = text.find(" ");
        var number = (space == null ? text : text.substring(0, space)).toNumber();
        return number == null ? -1 : number;
    }

    // "167 n" -> "n"
    static function lastLetter(text) {
        if (!(text instanceof Lang.String)) { return ""; }
        var space = text.find(" ");
        return space == null ? "" : text.substring(space + 1, text.length());
    }

    // -2 scende veloce, -1 scende, 0 stabile, 1 sale, 2 sale veloce; null se non si sa o manca il numero.
    static function trend() {
        if (current() == null || letter.length() != 1) { return null; }
        var at = "DdnrR".find(letter);
        return at == null ? null : at - 2;
    }

    // Il valore in mg/dL, oppure null se manca o ha piu' di 15 minuti.
    static function current() {
        var age = Time.now().value() - measured;
        return value > 0 && age >= -120 && age <= MAX_AGE_S ? value : null;
    }

    static function text() {
        var now = current();
        return now == null ? "--" : "" + now;
    }

    // Da quanti minuti e' la lettura, oppure null.
    static function minutes() {
        if (current() == null) { return null; }
        var age = Time.now().value() - measured;
        return age < 0 ? 0 : age / 60;
    }
}
