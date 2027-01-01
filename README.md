# Garmin7-Connector

Experimental direct Bluetooth Low Energy (BLE) connection research for Dexcom G7 sensors on compatible Garmin Connect IQ watches. The manifest lists a broad set of newer Forerunner, Fēnix 7/8/9, Epix, Enduro, Instinct, Venu, and vívoactive targets. The CI workflow exports a multi-product `.iq` package for the manifest and attempts a device-specific `.prg` for every product ID using the SDK image. Targets unavailable in that image are reported as warnings; physical validation remains necessary.

This is a **community testing project**, not a medical device. It is not validated for treatment decisions. Do not use it as a replacement for your prescribed CGM display, alerts, or medical advice.

## Current status

- **fēnix 7 (December 2026): working on one watch.** A fēnix 7 Sapphire Solar (firmware 28.08) paired directly with a Dexcom G7 in the watch slot (`03`) and showed repeated glucose readings. This was done with the local build this branch was cleaned from; this exact branch compiles and passes the host tests, but has not been run on a watch yet. Other models are untested.
- **Touch watches without UP/DOWN keys (December 2026): checked in the simulator only.** On watches such as the vivoactive 5 the four digits of the pairing code are now typed on a number pad; before, they could not be changed at all. A long touch opens the menu and swipes scroll the lists. Watches with both touch and keys keep the usual code screen, which also accepts taps. No touch-only watch has been tried with a real sensor yet.
- **Home page with arrow and last 3 hours, shorter menu (1 January 2027): checked in the simulator only.** The same screens, in Italian, have been on the fēnix 7 mentioned above since 31 December. Only the screens changed: pairing, reading the sensor and the background service are the same as before.
- **History and sensor pages (31 December 2026): checked in the simulator only.** The same pages have been on the fēnix 7 mentioned above since 26 December, and the zoom with the keys since 30 December. The version in this branch passes its tests in the fēnix 7 simulator, but has not been run on a watch yet. The Instinct E and the Instinct 3 Solar 45 mm give an app only 128 KB: there the two pages are left out, because they ran out of memory in the simulator. Without them the app opens in the simulator as before.
- Fresh KEKS pairing and authentication remain experimental.
- **Timing evidence is from the private Scout physical-watch investigation, not a successful Connector pairing.** Scout builds 423/425 recorded prompt `0A 00` acknowledgements followed by round-1 payload delays around 3.3 seconds and link loss in `WAIT_ROUND2`. A later Scout-only temporary probe (build 428, diagnostic `watch-probe/2` policy) recorded a matched round-0 ACK and queued/issued the first round-1 payload write 54 ms after that ACK, but the link still dropped in `WAIT_ROUND2` at 7.449 seconds after connect. That trace does not confirm whether the full payload reached the sensor; proof verification, completed authentication, and valid glucose delivery were not established. It also does not prove the earlier delay is fixed. Connector carries the corresponding prepared-round and paced-response experiment, but its own physical-watch success has not been established. See the Scout [BLE handshake guide](https://github.com/miketosh/garmin7-scout/blob/main/docs/BLE_HANDSHAKE_FIELD_GUIDE.md) and [runtime timing report](https://github.com/miketosh/garmin7-scout/blob/main/docs/CONNECT_IQ_RUNTIME_CONSTRAINTS.md).
- **Scout/Connector pacing divergence (2026-11-03):** Scout `main` iteration 72 disabled the round-1/2 CCCD keep-alive pacing (`paceRounds=false`); its current source chains no-response chunks on write callbacks and sends `0A n` after the final chunk callback. Connector's current `source/ScoutApp.mc` still has `paceRounds=true`, so it retains the earlier keep-alive-read/840 ms pacing path. The iteration-72 change has not yet been ported to Connector; this is a source-level difference, not evidence that either behavior succeeds on a real sensor. The Scout change is documented in its [runtime timing report §6.6](https://github.com/miketosh/garmin7-scout/blob/main/docs/CONNECT_IQ_RUNTIME_CONSTRAINTS.md#66-iteration-72-callback-chained-round-responses-pacing-disabled-2026-11-03).
- Automated tests and simulator sessions do not prove successful pairing with a real sensor.
- Physical-watch testing is required. Please report exact watch model, app commit/build, and sanitized diagnostic details when asking for help.
- Direct watch-to-sensor testing does not require xDrip. An optional phone bridge to an xDrip+ build with the Garmin watch module can set the collector mode, hand the watch a saved sensor key and receive its readings; see [docs/PHONE_BRIDGE.md](docs/PHONE_BRIDGE.md).
- This public repository is separate from the author's private development repository. It excludes personal watch logs, private defaults, and automatic log uploading.

## How it works

```mermaid
flowchart LR
    S["Dexcom G7 sensor"] -- "Bluetooth, every 5 minutes" --> A["G7 Scout on the watch<br/>open, or its background service"]
    A --> M["Watch storage<br/>last reading, history, sensor dates"]
    M --> V["Screens of the app"]
    A -- "complications G7, CGM, CGM Age" --> Q["Watch faces"]
    A -- "same complications" --> D["Optional data field"]
    D --> F["Activity file,<br/>chart in Garmin Connect"]
    P["Phone app or receiver"] -. "its own slot" .- S
```

Everything stays between the sensor and the watch: no server, no Internet and no phone are needed. The phone app keeps its own connection to the sensor.

## Screens

![Home, history, sensor page and the last day of a sensor, in the simulator with made-up numbers](docs/screens.png)

- **Home**: the number with its trend arrow, how old it is and the last 3 hours. On the last day of the sensor it also says how long is left.
- **Details** (menu, **For experts**): time of the last reading, trend, connection status, sensor name, battery.
- **Sensor**: when it was started, when it ends, and the last moment with the 12 hours of grace. The dates come from the sensor itself, with the first reading. Written for the 10-day G7: with the 15-day one the end date would be wrong.
- **History**: 3, 6, 12, 24 or 48 hours, with the lowest and the highest value. Dashed lines at 80 and 180 mg/dL; green below, yellow above (`LOW` and `HIGH` in `source/ScoutGraph.mc`). These are colours, not alarms. The history stays on the watch, in less than 3 KB, and grows from the first reading.

| | Home | History | Sensor, details |
|---|---|---|---|
| UP | sensor | fewer hours | home |
| DOWN | history | more hours | home |
| Tap | history | next length, then back to 3 hours | home |
| Swipe up / down | history / sensor | home | home |
| BACK or swipe right | leaves the app | home | home |
| START or long touch | menu | menu | menu |

The menu has **History**, **Sensor**, **Pairing code**, **Read when closed** and **For experts** (details, collector, status, debug info).

On the Instinct E and the Instinct 3 Solar 45 mm home shows only the number, and UP and DOWN go to the details and back.

## Before testing

Back up the watch first; [docs/RESTORE.md](docs/RESTORE.md) explains how, and how to recover if something goes wrong.

1. Confirm your watch model is listed in `manifest.xml`. The project is intended to support compatible BLE-capable Connect IQ watches, including Fenix models, but each model still needs compile and physical-device validation. The epix (Gen 2) and epix Pro (Gen 2) builds have been run against the simulated sensor (pairing, saved-key login and reading, within the watch's 240,000-instruction watchdog) and the dashboard checked on their 416×416 screen; no physical epix result yet.
2. Build the app using the Garmin Connect IQ SDK and your own developer signing key.
3. Install it using Garmin's supported developer workflow.
4. Open the app and enter **your own sensor's four-digit pairing code** in the pairing-code menu. The default is `----`, which disables collection entirely: the app does not scan or connect, including when a sensor identity or saved key was learned previously.
5. Check **Collector** in the menu, under **For experts**: the default *Watch as Watch* asks the sensor for its watch slot (`03`), which can coexist with a phone app on slot `02`. *Watch as App* uses slot `02` and must not share it with a phone app; *None* and *Phone as App* keep the watch off. See [docs/PHONE_BRIDGE.md](docs/PHONE_BRIDGE.md).
6. Keep your normal CGM and pump workflows available. This experiment is not a reliable glucose source.
7. Capture the watch's Connect IQ log locally if a test fails. Review it before sharing; remove personal identifiers, any glucose values you do not want to disclose, and credentials or pairing material.

## Build and test

The project uses Monkey C and the Garmin Connect IQ SDK. GitHub Actions runs host-side regression tests, fetches and validates the public xDrip G7 KEKS setup-QR material, generates the required Monkey C source only in the temporary build workspace, exports a multi-product `.iq` package from the manifest, and attempts side-loadable `.prg` builds for all manifest product IDs supported by the SDK image. On a GitHub Release, the `.iq` package and successful PRGs are attached as downloadable release assets. Pull-request and branch builds publish them as a 30-day Actions artifact. The workflow uses a temporary signing key for testing; it is not a persistent Connect IQ Store signing identity. The QR identity is embedded in the resulting binary, so the binary contains the same protocol setup material sourced from xDrip's published QR. This is not proof the sensor still accepts that identity.

```sh
python -m unittest discover -s tools -p 'test_*.py'
python tools/test_no_stop_session.py
```

A passing host test suite or compile is not proof that the sensor accepted the handshake. Use the device-specific PRG matching your watch when one is available. The `.iq` package is the multi-product Connect IQ export; a `.prg` is a device-targeted sideloadable build. Review the workflow summary/log for target-specific failures before assuming every manifest product received a PRG.

## Reporting a test

Open a GitHub issue with:
- Watch model (255 or 255 Music) and firmware version
- App commit or build identifier
- Whether this was fresh pairing or a saved-key reconnect
- Approximate attempt time and result
- A reviewed, sanitized log excerpt

Never attach an unreviewed full log, a developer signing key, GitHub token, or personal credentials.

## Contributing

Pull requests are welcome. Keep changes focused and include tests for protocol-state, BLE callback ordering, timeouts, and malformed input where relevant. Do not add personal logs, hard-coded pairing defaults, generated authentication material, or secrets. Describe physical-device validation separately from simulator/test results.

## Safety and scope

The app must not issue sensor session-start, session-stop, or reset commands. A missing or stale reading must not be presented as current. The project is experimental and may fail to pair, disconnect, or display no reading.

## License status

No license has been selected yet. Please do not assume this repository grants broad permission to redistribute or reuse the code. The maintainer should choose a license before accepting outside contributions for ongoing distribution.

## Reading diagnostic logs

For detailed usage, options, and troubleshooting, see the [tools README](tools/README.md) and [event-code reference](docs/LOG_CODES.md).


Compact watch logs can be expanded locally with the included PowerShell decoder. It replaces two-character event codes with readable event names, labels fields, expands boolean values, and reconstructs clock times from the log's timer deltas. It does not upload the log or contact a service.

From the repository root, run in Windows PowerShell 5.1 or PowerShell 7:

```powershell
powershell -ExecutionPolicy Bypass -File tools\decode_watch_log.ps1 -Path .\path\to\watch-log.txt
```

To save a decoded copy instead of printing it to the console:

```powershell
pwsh tools/decode_watch_log.ps1 -Path .\path\to\watch-log.txt -OutFile .\watch-log.decoded.txt
```

The original input is not modified. Older long-format log lines and unrecognized event codes are preserved rather than discarded. Review and sanitize decoded output before sharing: diagnostic logs may contain device names, raw advertisement bytes, and glucose values.


## Documentation

- [Tools README](tools/README.md) — how to decode watch TXT logs locally, command options, and privacy guidance.
- [Log record code reference](docs/LOG_CODES.md) — public event-code mappings and field layouts.
- [Collector setting and optional phone bridge](docs/PHONE_BRIDGE.md) — the five collector modes, slots, and the xDrip+ message contract.


## Reading with the app closed

Once the sensor is paired, the app can be closed. The watch wakes a small background service every five minutes, for up to 30 seconds. It logs in with the saved key, asks for the current reading, stores it and publishes it for watch faces. (Data fields are a special case: the Connect IQ compiler does not allow them the `ComplicationSubscriber` permission. An optional data field, and what it needs, is in [`campo-dati`](https://github.com/Stewieilkiwi/Garmin7-Connector/tree/main/campo-dati), in Italian.) The menu item **Read when closed** turns this on or off; it is on by default.

The service looks for the sensor by scanning, as the app does, and only around the time of a reading: a late wake-up (for example right after unplugging the cable) leaves Bluetooth alone and waits for the next one.

The service only uses the watch slot, never starts a new pairing and never sends session commands. It stops until the app is opened again after a rejected login, at the end of the sensor session, or when the watch has restarted. **So open the app once after every restart of the watch.**

| Label | Value | Without a valid reading |
|---|---|---|
| `G7` | the number in mg/dL | no value |
| `CGM` | `167 n`: number, space, trend letter (`R` rising fast, `r` rising, `n` steady, `d` falling, `D` falling fast, nothing when unknown) | `---` |
| `CGM Age` | time of the measurement, in seconds since 1970 | `-1` |

A number is withdrawn at most 15 minutes after its measurement. Anything that shows it should also check `CGM Age`. Two watch faces that do so are on the [`main` branch](https://github.com/Stewieilkiwi/Garmin7-Connector/tree/main) (`quadrante-base`, `quadrante-petali`; guides in Italian).

**Battery.** On one fēnix 7 Solar, with the app closed and the service on, the whole watch used 0.64% per hour during one night and 0.42% during the next (24 to 26 December 2026). The radio is on for about 20 seconds every 5 minutes. It was never measured with the service off, so how much of this is due to the app is not known.

This service has been running on one fēnix 7 Solar since 24 December 2026, and in its present form since 27 December 2026, in a private build with the same reading steps. This public build compiles and passes the host tests, but it has not run on a watch yet.

## Sensor-name matching

Before a sensor is bound, the name tried last is passed over for up to 12 s while the app looks for another G7 name. A Connect IQ scan reports an advertiser once unless its advertising restarts. So when the wait ends with nothing chosen, the scan restarts, and the passed-over name is taken. Without the restart, a sensor that advertises nonstop (such as a test peripheral) was never tried again (Scout, 2026-10-31). A real G7 usually stops advertising within the 12 s, so the passed-over name is taken at its next sighting: a name is passed over at most one wake in a row. Before that change the only G7 in range was passed over at every wake and never tried (Scout builds 429-430, 2026-11-05). Not yet run on a watch.

Advertised G7 names are compared case-insensitively so a change in Bluetooth name capitalization does not create a second logical sensor. The app preserves the original spelling received from the advertisement when saving `g7DeviceName`, `g7LastTriedName`, `g7SeenNames`, and wrong-name entries. Uppercase strings are temporary comparison keys only. When a previously bound sensor is seen again, its current advertised spelling is refreshed and persisted after the sensor accepts the connection.

An unbound candidate name is provisional: selecting an advertiser and requesting/establishing a BLE connection does not persist `g7DeviceName` or mark it bound. The current source calls `bindTargetDevice()` only after G7 application authentication and the watch-side bond are accepted (fresh KEKS completion or an authenticated, bonded saved-key login). A failed attempt releases the candidate so another eligible sensor can be tried. A scan result, connection callback, or OS-level BLE bond alone is not proof that the pairing code has been bound to that sensor.
