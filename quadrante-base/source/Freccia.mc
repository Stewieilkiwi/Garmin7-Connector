using Toybox.Math;

// Freccia della tendenza sotto la glicemia: linea sottile con la punta aperta. Dritta = stabile, inclinata =
// sale o scende (da 1 mg/dL al minuto), piu' ripida = veloce (da 2).
class Freccia {
    // level: -2 scende veloce, -1 scende, 0 stabile, 1 sale, 2 sale veloce. x, y = centro; head = punta, 0 = senza.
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
        if (head > 0) {
            line(dc, x, y, c, s, tip - head, -head * 0.75, tip, 0);
            line(dc, x, y, c, s, tip - head, head * 0.75, tip, 0);
        }
        dc.setPenWidth(1);
        if (dc has :setAntiAlias) { dc.setAntiAlias(false); }
    }

    // Da (a1, b1) a (a2, b2): a = lungo la freccia, b = di lato.
    static function line(dc, x, y, c, s, a1, b1, a2, b2) {
        dc.drawLine(x + a1 * c + b1 * s, y - a1 * s + b1 * c, x + a2 * c + b2 * s, y - a2 * s + b2 * c);
    }
}
