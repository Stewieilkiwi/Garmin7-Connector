using Toybox.Math;

// Freccia della tendenza: una linea sotto il numero. Dritta = stabile, inclinata = sale o scende (da 1 mg/dL
// al minuto), piu' ripida e corta = veloce (da 2). Usata dal campo dati e dal quadrante.
class Freccia {
    // level: -2 scende veloce, -1 scende, 0 stabile, 1 sale, 2 sale veloce. x, y = centro; room = altezza libera.
    static function draw(dc, x, y, width, room, level, pen) {
        var side = level < 0 ? -1 : 1;
        var steps = level * side;
        var angle = steps == 0 ? 0.0 : (steps == 1 ? 0.38 : 0.84);
        var c = Math.cos(angle);
        var s = Math.sin(angle);
        var length = width;
        if (steps > 0) {
            length = (room - pen * 2.2 * c) / s + pen;
            if (length > width) { length = width; }
        }
        s = s * side;
        var tip = length / 2.0;
        var head = pen * 2.6;
        var base = tip - head;
        var half = pen / 2.0;
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        fill(dc, x, y, c, s, [[-tip, -half], [base + 1, -half], [base + 1, half], [-tip, half]]);
        fill(dc, x, y, c, s, [[base, -head * 0.72], [tip, 0], [base, head * 0.72]]);
        if (dc has :setAntiAlias) { dc.setAntiAlias(false); }
    }

    // Punti [lungo la freccia, di lato] girati e messi sullo schermo.
    static function fill(dc, x, y, c, s, points) {
        var out = [];
        for (var i = 0; i < points.size(); i += 1) {
            var a = points[i][0];
            var b = points[i][1];
            out.add([Math.round(x + a * c + b * s).toNumber(), Math.round(y - a * s + b * c).toNumber()]);
        }
        dc.fillPolygon(out);
    }
}
