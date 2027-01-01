// For watches that give an app only 128 KB (Instinct E, Instinct 3 Solar 45 mm): the history and sensor pages do not
// fit there, so these empty classes take their place. monkey.jungle decides which ones are compiled.
(:background, :noHistory)
class ScoutHistory {
    static function add(mgdl, measured) { }
    static function seed(now) { }
}

(:background, :noHistory)
class ScoutSession {
    static function note(clockSeconds, now) { }
    static function clear() { }
    static function start() { return null; }
}

(:noHistory)
class ScoutGraph {
    static const AVAILABLE = false;
    static function reset() { }
    static function longer() { }
    static function zoom(out) { }
    static function draw(dc, w, h, now) { }
}

(:noHistory)
class ScoutSensorPage {
    static function draw(dc, w, h, now) { }
    static function menuText(begin) { return ""; }
}

(:noHistory)
class ScoutHome {
    static function draw(view, dc, w, h) { view.drawBig(dc, w, h); }
}
