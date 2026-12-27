using Toybox.Graphics;
using Toybox.System;
using Toybox.WatchUi;

// Touch support. Watches without UP/DOWN keys (vivoactive, Venu) type the pairing code on a number pad;
// watches with both keys and touch keep the usual code screen, which also accepts taps.
module ScoutTouch {
    function needsKeypad() {
        var settings = System.getDeviceSettings();
        var upDown = System.BUTTON_INPUT_UP | System.BUTTON_INPUT_DOWN;
        return settings.isTouchScreen && (settings.inputButtons & upDown) != upDown;
    }

    // item: the menu row to refresh, or null on the first run, when the screen opens by itself.
    function openCode(item) {
        var view = null;
        var delegate = null;
        if (needsKeypad()) {
            view = new ScoutKeypadView();
            delegate = new ScoutKeypadDelegate(view, item);
        } else {
            view = new ScoutCodeView();
            delegate = new ScoutCodeDelegate(view, item);
        }
        if (item == null) {
            WatchUi.pushView(view, delegate, WatchUi.SLIDE_IMMEDIATE);
        } else {
            ScoutScreens.push(view, delegate, WatchUi.SLIDE_LEFT);
        }
    }

    // Saves the code and leaves: back to the glucose screen, never to a menu that is about to time out.
    function saveCode(code, item) {
        ScoutView.savePairingCode(code);
        if (item == null) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        } else {
            ScoutScreens.closeAll();
        }
    }
}

class ScoutKeypadView extends WatchUi.View {
    static const KEYS = "123456789<0>";   // "<" deletes the last digit, ">" saves
    static const TOP = 0.43;
    static const STEP_X = 0.2;
    static const STEP_Y = 0.145;
    static const MIDDLE = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    var typed = "";

    function initialize() { View.initialize(); }

    // The key under a point, or null.
    static function keyAt(x, y, w, h) {
        var column = Toybox.Math.floor((x.toFloat() / w - 0.5) / STEP_X + 1.5).toNumber();
        var row = Toybox.Math.floor((y.toFloat() / h - TOP) / STEP_Y + 0.5).toNumber();
        if (column < 0 || column > 2 || row < 0 || row > 3) { return null; }
        var at = row * 3 + column;
        return KEYS.substring(at, at + 1);
    }

    function complete() { return typed.length() == 4; }

    // True when the code is complete and has to be saved.
    function press(key) {
        if (key == null) { return false; }
        if (key.equals(">")) { return complete(); }
        if (key.equals("<")) {
            if (typed.length() > 0) { typed = typed.substring(0, typed.length() - 1); }
        } else if (!complete()) {
            typed += key;
        }
        WatchUi.requestUpdate();
        return false;
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.drawText(w / 2, h * 0.115, Graphics.FONT_XTINY, "PAIRING CODE", MIDDLE);
        for (var i = 0; i < 4; i += 1) {
            var x = w * (0.5 + (i - 1.5) * 0.13);
            var filled = i < typed.length();
            if (filled) {
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                dc.drawText(x, h * 0.235, Graphics.FONT_MEDIUM, typed.substring(i, i + 1), MIDDLE);
            }
            dc.setColor(i == typed.length() ? Graphics.COLOR_ORANGE : Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(3);
            dc.drawLine(x - w * 0.045, h * 0.305, x + w * 0.045, h * 0.305);
        }
        for (var i = 0; i < 12; i += 1) {
            var x = w * (0.5 + (i % 3 - 1) * STEP_X);
            var y = h * (TOP + (i / 3) * STEP_Y);
            var key = KEYS.substring(i, i + 1);
            var save = key.equals(">");
            dc.setColor(save && complete() ? Graphics.COLOR_DK_GREEN : 0x2A2A2A, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, h * 0.066);
            dc.setColor(save && !complete() ? Graphics.COLOR_DK_GRAY : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            var s = h * 0.026;
            dc.setPenWidth(4);
            if (save) {
                dc.drawLine(x - s, y, x - s * 0.2, y + s * 0.8);
                dc.drawLine(x - s * 0.2, y + s * 0.8, x + s * 1.1, y - s * 0.8);
            } else if (key.equals("<")) {
                dc.drawLine(x + s, y, x - s, y);
                dc.drawLine(x - s, y, x - s * 0.2, y - s * 0.8);
                dc.drawLine(x - s, y, x - s * 0.2, y + s * 0.8);
            } else {
                dc.drawText(x, y, Graphics.FONT_SMALL, key, MIDDLE);
            }
        }
        dc.setPenWidth(1);
        if (dc has :setAntiAlias) { dc.setAntiAlias(false); }
    }
}

class ScoutKeypadDelegate extends WatchUi.InputDelegate {
    var view;
    var menuItem;

    function initialize(keypad, item) {
        InputDelegate.initialize();
        view = keypad;
        menuItem = item;
    }

    function onTap(clickEvent) {
        ScoutScreens.touch();
        var at = clickEvent.getCoordinates();
        var settings = System.getDeviceSettings();
        if (view.press(ScoutKeypadView.keyAt(at[0], at[1], settings.screenWidth, settings.screenHeight))) {
            ScoutTouch.saveCode(view.typed, menuItem);
        }
        return true;
    }

    function onSwipe(swipeEvent) {
        if (swipeEvent.getDirection() == WatchUi.SWIPE_RIGHT) { ScoutScreens.back(); }
        return true;
    }

    // BACK leaves without saving.
    function onKey(keyEvent) {
        if (keyEvent.getKey() != WatchUi.KEY_ESC) { return false; }
        ScoutScreens.back();
        return true;
    }
}
