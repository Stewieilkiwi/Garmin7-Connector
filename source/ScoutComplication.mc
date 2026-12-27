using Toybox.Complications;
using Toybox.Lang;

// Three values for watch faces and data fields:
//   "G7"      = the number alone, in mg/dL (Face It and faces that show any published value)
//   "CGM"     = "167 n": number, space, trend letter (R r n d D, or nothing when unknown)
//   "CGM Age" = time of the measurement, in seconds since 1970, so an old number can be recognised
// Without a valid reading: no value, "---" and "-1".
(:background)
class ScoutComplication {
    static const ID = 0;
    static const CGM_ID = 1;
    static const AGE_ID = 2;

    static var published = null;

    static var publishedMeasured = 0;

    static var lastResult = "--";

    static function isSupported() {
        return Toybox has :Complications;
    }

    static function publish() { publishAt(ScoutReading.nowEpoch()); }

    static function publishAt(now) {
        var entry = ScoutReading.load();
        var value = ScoutReading.isCurrent(entry, now) ? entry[ScoutReading.VALUE] : -1;
        if (published != null && published == value &&
            (value < 0 || publishedMeasured == entry[ScoutReading.MEASURED])) {
            return;
        }
        if (send(value, entry)) {
            published = value;
            publishedMeasured = value < 0 ? 0 : entry[ScoutReading.MEASURED];
        }
    }

    static function send(value, entry) {
        if (!isSupported()) {
            lastResult = "unsupported";
            return false;
        }
        try {
            Complications.updateComplication(ID, {
                :value => value < 0 ? null : value,
                :unit => "mg/dL"
            });
            Complications.updateComplication(CGM_ID, {
                :value => value < 0 ? "---" : value + " " + ScoutRecent.letter(entry)
            });
            Complications.updateComplication(AGE_ID, {
                :value => value < 0 ? "-1" : "" + entry[ScoutReading.MEASURED]
            });
        } catch (e) {
            lastResult = "error";
            return false;
        }
        lastResult = value < 0 ? "none" : "" + value;
        return true;
    }
}
