using Toybox.Activity;
using Toybox.Application;
using Toybox.Background;
using Toybox.BluetoothLowEnergy as Ble;
using Toybox.Cryptography;
using Toybox.Lang;
using Toybox.System;
using Toybox.Time;

// Reading with the app closed. The watch wakes this service every 5 minutes, for 30 s at most: it connects
// to the sensor already paired, with the saved key, asks for the glucose (4E), stores it and publishes it.
// It never starts a new pairing and never sends session commands.
// Protection against restart loops: if the watch restarted since the app was last closed, the service leaves
// Bluetooth alone until the app is opened again. It can be turned off from the menu.
(:background)
class ScoutServiceDelegate extends System.ServiceDelegate {
    function initialize() { ServiceDelegate.initialize(); }
    function onTemporalEvent() { ScoutBg.run(); }
}

(:background)
class ScoutBg {
    static const PERIOD_S = 300;
    static const LEAD_S = 14;        // wake 14 s early: the watch starts the service 0 to 7 s late, and less than 7 s was never tried
    static const LATE_S = 3;         // more than 3 s late: wait for the next reading
    static const MARGIN_S = 10;      // tolerated delay of a wake-up
    static const TAIL_S = 12;        // the sensor still answers up to this long after a reading
    static const PHASE_OK_S = 43200; // after 12 hours without readings the sensor's timing is no longer reliable
    static const BOOT_SLACK_S = 120; // small clock corrections are not a restart
    static const ON_KEY = "bgOn";
    static const BOOT_KEY = "bgBoot";
    static const BLOCK_KEY = "bgBlocked";
    static const TRIES_KEY = "bgTries";
    static var reader = null;
    static var fresh = false;
    static var woke = null; // time of this wake-up, when running as the service

    static function now() { return Time.now().value(); }

    static function get(key) {
        try { return Application.Storage.getValue(key); } catch (e) { return null; }
    }

    static function put(key, value) {
        try { Application.Storage.setValue(key, value); } catch (e) { }
    }

    static function remove(key) {
        try { Application.Storage.deleteValue(key); } catch (e) { }
    }

    static function isOn() {
        var on = get(ON_KEY);
        return !(on instanceof Lang.Boolean) || on;   // on by default: watch faces and the data field need it
    }

    // ---- app side
    static function toggle() { put(ON_KEY, !isOn()); }

    // While the app is open it does the reading, so the service must not start.
    static function onAppOpened() {
        cancel();
        remove(BLOCK_KEY);
        put(TRIES_KEY, 0);
    }

    static function onAppClosed(blockReason) {
        put(BOOT_KEY, bootEpoch());
        fresh = true; // opening the app resets the 5-minute minimum wait
        if (blockReason != null) { block(blockReason); } else { arm(); }
    }

    // ---- restarts
    static function bootEpoch() { return now() - System.getTimer() / 1000; }

    static function sameBoot() {
        var saved = get(BOOT_KEY);
        if (!(saved instanceof Lang.Number)) { return false; }
        var moved = bootEpoch() - saved;
        return moved > -BOOT_SLACK_S && moved < BOOT_SLACK_S;
    }

    // ---- when to wake up
    static function mayRead() { return isOn() && get(BLOCK_KEY) == null && ready() && sameBoot(); }

    // Book the next wake-up and decide whether the number may stay: only if it will still be valid by then,
    // because nothing can remove it earlier. Without a next wake-up it is removed now.
    static function arm() {
        var at = mayRead() ? nextRead() : clearAt();
        if (at < 0) { cancel(); } else if (!register(at)) { at = -1; }
        ScoutComplication.publishAt(at < 0 ? now() + ScoutReading.MAX_CURRENT_AGE_S + 1 : at + MARGIN_S);
    }

    static function cancel() {
        try { Background.deleteTemporalEvent(); } catch (e) { }
    }

    static function earliest() {
        var soon = now() + 1;
        if (fresh) { return soon; }
        var last = null;
        try { last = Background.getLastTemporalEventTime(); } catch (e) { last = null; }
        var from = last == null ? null : last.value();
        // The system time is more accurate, but it may still be the one of the previous wake-up.
        if (woke != null && (from == null || from < woke - 60)) { from = woke; }
        return (from != null && from + PERIOD_S > soon) ? from + PERIOD_S : soon;
    }

    // Without background reading one job is left: remove the number when it expires.
    static function clearAt() {
        var entry = ScoutReading.reload();
        if (!ScoutReading.isCurrent(entry, now())) { return -1; }
        var due = entry[ScoutReading.MEASURED] + ScoutReading.MAX_CURRENT_AGE_S - LEAD_S;
        return due >= earliest() ? due : -1;
    }

    static function nextRead() {
        var from = earliest();
        // Sensor out of reach for an hour: try every 15 minutes instead of every 5.
        var tries = get(TRIES_KEY);
        if (tries instanceof Lang.Number && tries >= 12) { from += 2 * PERIOD_S; }
        var entry = ScoutReading.reload();
        return entry == null ? from : align(from, entry[ScoutReading.MEASURED]);
    }

    // First useful moment from 'from' on, relative to the time of the readings (every 300 s).
    static function align(from, measured) {
        var off = (from - measured) % PERIOD_S;
        if (off < 0) { off += PERIOD_S; }
        if (off <= LATE_S || off >= PERIOD_S - LEAD_S) { return from; }
        return from + PERIOD_S - LEAD_S - off;
    }

    static function register(epoch) {
        try {
            Background.registerForTemporalEvent(new Time.Moment(epoch));
            return true;
        } catch (e) {
            ScoutLog.println("QRregister:" + e);
        }
        // Time refused: start again in 5 minutes anyway, and realign at that wake-up.
        try {
            Background.registerForTemporalEvent(new Time.Duration(PERIOD_S));
            return true;
        } catch (e2) { }
        return false;
    }

    static function savedKey() {
        var hex = get("savedAuthKeyHex");
        return (hex instanceof Lang.String && hex.length() == 32) ? hex : null;
    }

    static function sensorName() {
        var name = get("g7DeviceName");
        return (name instanceof Lang.String && name.length() >= 5) ? name : null;
    }

    static function ready() { return savedKey() != null && sensorName() != null; }

    // Rejected, or sensor finished: stop until the app is opened again. Four rejections in a row
    // would silence the sensor for every receiver.
    static function block(reason) {
        put(BLOCK_KEY, reason);
        ScoutLog.println("QRblock:" + reason);
        arm();
    }

    // Late wake-up, for example right after unplugging the cable: the sensor is asleep. Using Bluetooth now gives
    // no reading, and if the app is opened at that moment the connection stays stuck (3 times out of 3 on a fenix 7).
    static function offSchedule(at, entry) {
        if (entry == null) { return false; }
        var age = at - entry[ScoutReading.MEASURED];
        if (age < 0 || age > PHASE_OK_S) { return false; }
        var off = age % PERIOD_S;
        return off > TAIL_S && off < PERIOD_S - LEAD_S - MARGIN_S;
    }

    // ---- the service
    static function run() {
        woke = now();
        if (!mayRead()) {
            if (isOn() && get(BLOCK_KEY) == null && !sameBoot()) { block("restart"); } else { arm(); }
            Background.exit(null);
            return;
        }
        arm(); // before touching Bluetooth: if anything goes wrong the cycle goes on
        if (offSchedule(woke, ScoutReading.reload())) {
            ScoutLog.println("QF" + ScoutLog.clock());
            Background.exit(null);
            return;
        }
        var tries = get(TRIES_KEY);
        tries = tries instanceof Lang.Number ? tries : 0;
        put(TRIES_KEY, tries + 1); // back to 0 when a reading succeeds
        ScoutLog.println("QW" + ScoutLog.clock() + ":" + tries);
        reader = new ScoutBgReader(tries);
        reader.begin();
    }
}

(:background)
class ScoutBgReader extends Ble.BleDelegate {
    static const S_LINK = 0;
    static const S_HELLO = 1;    // 02 sent, waiting for 03
    static const S_GAP = 2;      // 03 received: a few idle reads, then 04
    static const S_WAIT05 = 3;
    static const S_CONTROL = 4;  // accepted: enable notifications on 3534
    static const S_ASK = 5;
    static const S_WAIT4E = 6;
    static const S_DONE = 7;
    static const GAP_MS = 250;     // same pause as the app before 04
    static const WAIT05_MS = 900;

    var tries;
    var step = 0;
    var startMs;
    var busy = false;
    var sinceMs = 0;
    var missing05 = false;
    var via = "-";
    var device = null;
    var auth = null;
    var control = null;
    var uuidService;
    var uuidAuth;
    var uuidControl;
    var token = null;
    var answer = null;

    function initialize(triesSoFar) {
        BleDelegate.initialize();
        tries = triesSoFar;
        startMs = System.getTimer();
        uuidService = Ble.stringToUuid("F8083532-849E-531C-C594-30F1F86A4EA5");
        uuidControl = Ble.stringToUuid("F8083534-849E-531C-C594-30F1F86A4EA5");
        uuidAuth = Ble.stringToUuid("F8083535-849E-531C-C594-30F1F86A4EA5");
    }

    function begin() {
        try {
            Ble.setDelegate(self);
            var cccd = Ble.cccdUuid();
            Ble.registerProfile({
                :uuid => uuidService,
                :characteristics => [
                    { :uuid => uuidControl, :descriptors => [cccd] },
                    { :uuid => uuidAuth, :descriptors => [cccd] }
                ]
            });
        } catch (e) {
            finish("profile:" + e);
        }
    }

    function onProfileRegister(uuid, status) {
        if (step != S_LINK || device != null) { return; }
        if (status != Ble.STATUS_SUCCESS) { finish("profile-status:" + status); return; }
        try {
            // One way only: scan, as the app does. Waiting on a pending connection to the bonded sensor was removed:
            // its first attempt failed 14 times out of 90, against 11 out of 301, and it could leave Bluetooth stuck.
            var held = paired();
            if (held != null) {
                via = "paired";
                device = held;
                if (held.isConnected()) { onConnectedStateChanged(held, Ble.CONNECTION_STATE_CONNECTED); }
                return;
            }
            via = "scan";
            Ble.setScanState(Ble.SCAN_STATE_SCANNING);
        } catch (e) {
            finish("connect:" + e);
        }
    }

    function sameName(name) {
        var wanted = ScoutBg.sensorName();
        return name != null && wanted != null && name.toUpper().equals(wanted.toUpper());
    }

    function paired() {
        var list = Ble.getPairedDevices();
        for (var d = list.next(); d != null; d = list.next()) {
            if (sameName((d as Ble.Device).getName())) { return d; }
        }
        return null;
    }

    function onScanResults(results) {
        for (var r = results.next(); r != null; r = results.next()) {
            if (device == null && step == S_LINK && sameName((r as Ble.ScanResult).getDeviceName())) {
                try {
                    Ble.setScanState(Ble.SCAN_STATE_OFF);
                    device = Ble.pairDevice(r as Ble.ScanResult);
                } catch (e) {
                    finish("pair:" + e);
                }
                return;
            }
        }
    }

    function onConnectedStateChanged(connected, state) {
        if (state != Ble.CONNECTION_STATE_CONNECTED) {
            if (step != S_DONE && step != S_LINK) { finish("drop:" + step); }
            return;
        }
        if (step != S_LINK) { return; }
        if (connected == null) { finish("gatt"); return; } // the link dropped while it was opening
        device = connected;
        try {
            var service = connected.getService(uuidService);
            auth = service == null ? null : service.getCharacteristic(uuidAuth);
            control = service == null ? null : service.getCharacteristic(uuidControl);
            if (auth == null || control == null) { finish("gatt"); return; }
            step = S_HELLO;
            enable(auth);
        } catch (e) {
            finish("gatt:" + e);
        }
    }

    function enable(characteristic) {
        busy = true;
        characteristic.getDescriptor(Ble.cccdUuid()).requestWrite([0x02, 0x00]b);
    }

    function write(characteristic, bytes) {
        busy = true;
        characteristic.requestWrite(bytes, { :writeType => Ble.WRITE_TYPE_WITH_RESPONSE });
    }

    function onDescriptorWrite(descriptor, status) {
        busy = false;
        if (step == S_DONE) { return; }
        if (status != Ble.STATUS_SUCCESS) { finish("cccd:" + step + ":" + status); return; }
        try {
            if (step == S_HELLO) {
                token = Cryptography.randomBytes(8);
                var hello = [0x02]b;
                hello.addAll(token);
                hello.add(0x03); // the watch slot, never the phone's
                write(auth, hello);
            } else if (step == S_ASK) {
                step = S_WAIT4E;
                write(control, [0x4E]b);
            }
        } catch (e) {
            finish("write:" + step + ":" + e);
        }
    }

    function onCharacteristicWrite(characteristic, status) {
        busy = false;
        if (step == S_DONE) { return; }
        if (status != Ble.STATUS_SUCCESS) { finish("tx:" + step + ":" + status); return; }
        next();
    }

    function onDescriptorRead(descriptor, status, value) {
        busy = false;
        next();
    }

    // One request at a time. There are no timers in the background: idle reads act as the pause.
    function next() {
        if (busy || step == S_DONE) { return; }
        try {
            if (step == S_GAP) {
                if (System.getTimer() - sinceMs < GAP_MS) { pause(); return; }
                step = S_WAIT05;
                sinceMs = System.getTimer();
                write(auth, answer);
            } else if (step == S_WAIT05) {
                if (System.getTimer() - sinceMs < WAIT05_MS) { pause(); return; }
                missing05 = true; // acknowledged but no 05: if we were accepted, 4E answers anyway
                step = S_CONTROL;
                next();
            } else if (step == S_CONTROL) {
                step = S_ASK;
                enable(control);
            }
        } catch (e) {
            finish("next:" + step + ":" + e);
        }
    }

    function pause() {
        busy = true;
        auth.getDescriptor(Ble.cccdUuid()).requestRead();
    }

    function onCharacteristicChanged(characteristic, value) {
        if (step == S_DONE || value == null || value.size() == 0) { return; }
        var op = value[0] & 0xFF;
        if (uuidControl.equals(characteristic.getUuid())) {
            if (op == 0x4E) { onGlucose(value); }
            return;
        }
        if (op == 0x03 && step == S_HELLO && value.size() >= 17) {
            onChallenge(value);
        } else if (op == 0x05 && value.size() >= 3) {
            onStatus(value[1] & 0xFF, value[2] & 0xFF);
        }
    }

    function encryptTwice(source, offset) {
        var plain = new [16]b;
        for (var i = 0; i < 8; i += 1) {
            plain[i] = source[offset + i];
            plain[i + 8] = source[offset + i];
        }
        var hex = ScoutBg.savedKey();
        var key = new [16]b;
        for (var k = 0; k < 16; k += 1) { key[k] = nibble(hex, 2 * k) * 16 + nibble(hex, 2 * k + 1); }
        return new Cryptography.Cipher({
            :algorithm => Cryptography.CIPHER_AES128,
            :mode => Cryptography.MODE_ECB,
            :key => key
        }).encrypt(plain);
    }

    function nibble(hex, at) {
        return "0123456789ABCDEF".find(hex.substring(at, at + 1).toUpper());
    }

    function onChallenge(value) {
        try {
            var proof = encryptTwice(token, 0);
            for (var i = 0; i < 8; i += 1) {
                if ((proof[i] & 0xFF) != (value[i + 1] & 0xFF)) {
                    ScoutBg.block("key"); // never answer with a key that is no longer the right one
                    finish("key-mismatch");
                    return;
                }
            }
            answer = [0x04]b;
            answer.addAll(encryptTwice(value, 9).slice(0, 8));
            step = S_GAP;
            sinceMs = System.getTimer();
            next();
        } catch (e) {
            finish("challenge:" + e);
        }
    }

    function onStatus(accepted, bond) {
        if (accepted != 1) {
            ScoutBg.block("rejected-" + bond);
            finish("rejected:" + bond);
            return;
        }
        if (step != S_WAIT05) { return; }
        var linked = false;
        try { linked = device != null && device.isBonded(); } catch (e) { linked = false; }
        if (bond != 1 && !(bond == 2 && linked)) {
            if (tries >= 3) { ScoutBg.block("bond-" + bond); }
            finish("not-bonded:" + bond);
            return;
        }
        step = S_CONTROL;
        next();
    }

    static function u32(b, at) { return u16(b, at) | (u16(b, at + 2) << 16); }
    static function u16(b, at) { return (b[at] & 0xFF) | ((b[at + 1] & 0xFF) << 8); }

    function onGlucose(b) {
        if (b.size() < 19 || (b[1] & 0xFF) != 0) { finish("4e-short:" + b.size()); return; }
        var state = b[14] & 0xFF;
        if (state == 1 || (state >= 15 && state <= 17) || state == 22 || (state >= 24 && state <= 26)) {
            ScoutReading.clear();
            ScoutBg.block("session-" + state);
            finish("session:" + state);
            return;
        }
        ScoutSession.note(u32(b, 2), ScoutReading.nowEpoch());
        var age = u16(b, 10);
        var raw = u16(b, 12);
        if (state != 6 || raw == 0xFFFF || age > 900 || (b[18] & 0x10) != 0) {
            finish("no-value:" + state + ":" + age);
            return;
        }
        var rate = b[15] & 0xFF;
        ScoutReading.record(raw & 0x0FFF, direction(raw & 0x0FFF, u16(b, 6)), u16(b, 6), age,
            rate > 127 ? rate - 256 : rate);
        ScoutBg.put(ScoutBg.TRIES_KEY, 0);
        ScoutBg.arm(); // with the time just measured: this also publishes the new number
        finish("ok:" + age + ":" + (ScoutComplication.lastResult.equals("error") ? "error" : "sent"));
    }

    // As in the app: compared with the previous reading, if it is still valid.
    function direction(value, sequence) {
        var before = ScoutReading.load();
        if (!ScoutReading.isCurrent(before, ScoutReading.nowEpoch())) { return 0; }
        if (before[ScoutReading.SEQUENCE] == sequence) { return before[ScoutReading.TREND]; }
        return value > before[ScoutReading.VALUE] ? 1 : (value < before[ScoutReading.VALUE] ? -1 : 0);
    }

    // One log line per wake-up: result, way, tries, missing 05, duration. Never the glucose.
    function finish(result) {
        if (step == S_DONE) { return; }
        step = S_DONE;
        if (via.equals("scan")) {
            try { Ble.setScanState(Ble.SCAN_STATE_OFF); } catch (e) { }
        }
        ScoutLog.println("QR" + result + ":" + via + ":" + tries + ":" + missing05 + ":" +
            (System.getTimer() - startMs));
        Background.exit(null);
    }
}
