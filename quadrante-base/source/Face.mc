using Toybox.Application;
using Toybox.Complications;
using Toybox.Graphics;
using Toybox.System;
using Toybox.WatchUi;

// Quadrante di partenza: ora, glicemia e freccia. Si modifica solo questo file.
// Le posizioni sono in parti dello schermo (0.5 = a meta'), cosi' va bene per ogni modello.
class Look {
    static const BACKGROUND = 0x000000;
    static const CLOCK = 0xFFFFFF;

    static const CLOCK_AT = [0.50, 0.58];
    static const GLUCOSE_AT = [0.50, 0.24];
    static const ARROW_AT = [0.50, 0.36];
    static const CLOCK_FONT = Graphics.FONT_NUMBER_THAI_HOT;
    static const GLUCOSE_FONT = Graphics.FONT_LARGE;

    // Colore del numero: sotto LOW, sopra HIGH, e in mezzo.
    static const LOW = 80;
    static const HIGH = 180;
    static const GLUCOSE_LOW = 0xFFFFFF;
    static const GLUCOSE_HIGH = 0xFFFFFF;
    static const GLUCOSE_OK = 0xFFFFFF;
}

class FaceApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function getInitialView() { return [ new FaceView(), new FaceDelegate() ]; }
}

// Tenendo premuto il dito sulla glicemia si apre G7 Scout.
class FaceDelegate extends WatchUi.WatchFaceDelegate {
    function initialize() { WatchFaceDelegate.initialize(); }

    function onPress(event) {
        var size = System.getDeviceSettings();
        var at = event.getCoordinates();
        var x = (at[0] - Look.GLUCOSE_AT[0] * size.screenWidth).abs();
        var y = (at[1] - Look.GLUCOSE_AT[1] * size.screenHeight).abs();
        if (Glucose.id == null || x > size.screenWidth * 0.2 || y > size.screenHeight * 0.12) { return false; }
        try { Complications.exitTo(Glucose.id); } catch (e) { return false; }
        return true;
    }
}

class FaceView extends WatchUi.WatchFace {
    static const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    function initialize() { WatchFace.initialize(); }

    function onUpdate(dc) {
        Glucose.refresh();
        dc.setColor(Look.CLOCK, Look.BACKGROUND);
        dc.clear();
        drawClock(dc);
        drawGlucose(dc);
    }

    // 12 o 24 ore: segue l'impostazione dell'orologio.
    function drawClock(dc) {
        var clock = System.getClockTime();
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) { hour = hour % 12 == 0 ? 12 : hour % 12; }
        write(dc, Look.CLOCK_AT, Look.CLOCK_FONT, Look.CLOCK, hour + ":" + clock.min.format("%02d"));
    }

    function drawGlucose(dc) {
        var value = Glucose.current();
        var color = Look.GLUCOSE_OK;
        if (value != null && value < Look.LOW) { color = Look.GLUCOSE_LOW; }
        if (value != null && value > Look.HIGH) { color = Look.GLUCOSE_HIGH; }
        write(dc, Look.GLUCOSE_AT, Look.GLUCOSE_FONT, color, Glucose.text());
        var trend = Glucose.trend();
        if (trend == null) { return; }
        var w = dc.getWidth();
        Freccia.draw(dc, (Look.ARROW_AT[0] * w).toNumber(), (Look.ARROW_AT[1] * dc.getHeight()).toNumber(),
            w / 10, w / 20, trend, 2, 5);
    }

    function write(dc, at, font, color, text) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(at[0] * dc.getWidth(), at[1] * dc.getHeight(), font, text, CENTER);
    }
}
