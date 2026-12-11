# Ground-station bridge (Raspberry Pi 3B+)

A dedicated Pi carries the ground SiK radio, so the phone connects over WiFi and the radio can sit high on a pole.

```
boat SiK  ~~~  ground SiK --USB--> Pi 3B+ (mavlink-router) --WiFi "BaitBoat"--> phone (QGroundControl)
                                                           --Ethernet/TCP 5760--> laptop (Mission Planner / QGC)
```

Status 2026-12-11: working on the bench and in use from the phone. Boat link verified at 0.06 to 0.10 % loss, internet sharing tested with and without the Ethernet cable, card read-only. **Not yet tested at range.**

## The Pi

| Item | Value |
|---|---|
| OS | Raspberry Pi OS Lite 64-bit (Debian 13), hostname `baitboat` |
| Login | user `cobus`; SSH key `~/.ssh/id_ed25519_pi3` on the Ubuntu VM |
| Ethernet | DHCP from the home router (192.168.0.103 on 2026-12-11), `baitboat.local` |
| Home WiFi | With the cable out the Pi is still reachable at home through its `DataSky` client address (192.168.0.116 on 2026-12-11) |
| Hotspot | SSID `BaitBoat`, WPA2, Pi is `10.42.0.1` (NetworkManager connection `hotspot` on `uap0`, shared mode; channel follows the phone hotspot) |
| WiFi country | ZA |

## Software

- `mavlink-router` built from source in `~/mavlink-router` (commit `5e38c7a`), installed as `/usr/bin/mavlink-routerd`, service `mavlink-router` (enabled, restarts every 3 s until the radio is present).
- Config `/etc/mavlink-router/main.conf`:
  - UART `/dev/sik` at 57600, no flow control.
  - UDP broadcast to `10.42.0.255:14550`: QGroundControl on the phone connects by itself.
  - TCP server on 5760 (all interfaces): Mission Planner or QGC from a laptop, also over Ethernet.
- `/etc/udev/rules.d/99-sik-radio.rules`: any USB serial device becomes `/dev/sik` (the radio is the only one on this Pi).

## Using it

1. Plug the radio into the Pi, power the Pi, wait about 40 s.
2. Join WiFi `BaitBoat` on the phone and open QGroundControl.
3. Cache map tiles first: the hotspot has no internet at the water.

## Checks

```
ssh -i ~/.ssh/id_ed25519_pi3 cobus@baitboat.local
systemctl status mavlink-router
journalctl -u mavlink-router -n 20
```

## Battery HAT

A 2×18650 UPS HAT is fitted. Its INA219 monitor answers at I2C address `0x42` on bus 1 (I2C enabled, `i2c-tools` installed). First reading 2026-12-11: 8.07 V, about 86 % (percentage = (V − 6.0) / 2.4), about 0.4 A discharging. The current figure assumes a 0.1 Ω shunt (Waveshare UPS HAT layout); the HAT model is not confirmed.

### Battery page and warnings (built 2026-12-11)

Source in [`ground-station/`](../ground-station/): `gs_battery.py`, `page.html`, `gs-battery.service`, and the router's `main.conf`. On the Pi the files live in `/opt/gs-battery/`, service `gs-battery` (enabled, runs as `cobus`, standard-library Python only).

- **Status page:** `http://10.42.0.1` on the hotspot (or the Pi's Ethernet address). Shows battery %, voltage, current, power, whether the boat's heartbeat is arriving, and the last warning. JSON at `/api/status`.
- **Warnings in QGroundControl:** a MAVLink `STATUSTEXT` at 20 % (warning, repeated every 5 min) and 10 % (critical, every 2 min), averaged over 30 s, not sent while charging. Sent as system 1, component 191 through a local router endpoint (UDP 127.0.0.1:14600).
- **Second battery in QGroundControl:** the HAT is also reported once a second as `BATTERY_STATUS` id 1, so QGroundControl lists it as the boat's second battery beside the boat's own pack (id 0). Confirmed on the phone 2026-12-11. The percentage reads high while the HAT is charging, because it is worked out from voltage.
- **Not over the air:** the router's radio endpoint has `BlockSrcCompOut = 191`, so the Pi's own heartbeat and warnings stay on the ground side.
- **Test button** on the page sends "Ground station battery test message".

Redeploy after an edit: copy the files to `/opt/gs-battery/` (and `main.conf` to `/etc/mavlink-router/`), then `sudo systemctl restart mavlink-router gs-battery`.

## Packet loss: what was measured (2026-12-11)

| Situation | Traffic from the boat | Lost |
|---|---|---|
| Normal telemetry, QGroundControl connected, 2 min | 54 messages/s, 1.9 kB/s | 0 to 0.2 % |
| Parameter download while QGroundControl was also busy, 100 s | 62 messages/s, 2.2 kB/s | 14.5 % (868 of 5 984) |

The boat radio's serial overflow counter (`srx` in `RTI7`) did not move in 45 s of normal telemetry and ran from 60 217 to its maximum 65 535 during the lossy download. The loss is the boat radio's input buffer overflowing when the autopilot sends more than the air link carries (about 2.2 kB/s); nothing tells the autopilot to slow down.

Radio settings, identical on both ends: SiK 1.9 on HM-TRP, 433.050 to 433.100 MHz, 10 channels, `AIR_SPEED` 64, `TXPOWER` 11, `ECC` 1, `MAVLINK` 1, `RTSCTS` 0, `NETID` 25. No `RADIO_STATUS` reaches the ground station. Bench signal: RSSI 171 to 179 both ways; noise 28 to 31 at the ground radio, 65 to 77 at the boat radio.

**MAVLink 1 on `SERIAL1` was tried and reverted (2026-12-11).** No `RADIO_STATUS` appeared, the overflow counter kept climbing (663 to 1 734 in about 10 minutes), steady loss rose to 1.0 to 1.6 %, and QGroundControl did not always finish the parameter list. `SERIAL1_PROTOCOL` is back at 2.

**Later the same day:** a three-minute capture of both directions showed loss (up to 23 % in a 10 s window) only around QGroundControl start-ups, when its parameter and mission downloads sit on top of the telemetry it requests (about 48 messages/s, 1.7 kB/s). Quiet stretches lost nothing. The phone's uplink was heartbeats only (about 21 B/s), and the ground radio counted no receive errors.

**Stream rates saved on the boat for the radio port (`MAV2_*`; `MAV1_*` is USB):** `RAW_SENS` 1, `EXT_STAT` 1, `RC_CHAN` 1, `RAW_CTRL` 1, `POSITION` 2, `EXTRA1` 4, `EXTRA2` 2, `EXTRA3` 1 (were 2, 2, 2, 1, 3, 10, 10, 3). They only hold if QGroundControl is set to leave all streams to the vehicle; otherwise it requests its own rates at every start.

Restarting `mavlink-router` makes QGroundControl download the parameters again, which is itself a burst.

To read the radios: stop `mavlink-router`, open `/dev/sik` at 57600, send `+++` (1 s silence either side), then `ATI5`, `RTI5`, `RTI7`, `ATO`, and start the router again. Telemetry pauses for about 15 s.

### Result (2026-12-11, about 12:50)

With QGroundControl's "Request start of MAVLink telemetry streams (ArduPilot only)" switched **off** (Application Settings, Telemetry, Stream Rates) and the `MAV2_*` rates above, three minutes including three QGroundControl start-ups lost **3 of 5 088 messages (0.06 %)**. Steady traffic is about 1.0 kB/s (28 messages/s); start-ups peak at about 1.7 kB/s.

QGroundControl had been writing its own rates back to `MAV2_*` at every start while that switch was on. A changed `MAV2_*` value does not alter the live rates until a reboot or a `REQUEST_DATA_STREAM`.

**Measurement caveat:** the loss figures above for QGroundControl start-ups (5 to 23 %) are overstated. The router sends replies addressed to the phone (file transfer, mission items, acknowledgements) only to the phone, so a second client sees gaps in the sequence numbers that are not losses. Real overflow did occur (the boat radio's counter rose and one parameter download came up short); how much is not known.

To measure properly, `main.conf` now has `SnifferSysid = 251`: a client that connects to TCP 5760 and sends heartbeats as system 251 receives a copy of everything. `BlockSrcSysOut = 251` keeps its heartbeats off the radio.

## Internet through a phone hotspot (2026-12-11)

The Pi can join a phone's hotspot and share that internet to the `BaitBoat` hotspot, so a phone without a SIM gets maps at the water.

- The one WiFi chip is client (`wlan0`) and hotspot (`uap0`) at once, but only on **one channel**. With the hotspot on channel 1 and the phone on channel 6 the client associated and never got an address.
- `uap0.service` creates the `uap0` interface at boot; the NetworkManager connection `hotspot` runs on it.
- Known networks are the NetworkManager connections on `wlan0` whose names start with `uplink-`, tried in name order: `uplink-1-home` (the home WiFi) and `uplink-2-phone` (the phone hotspot). Names and passwords are stored only there. Their autoconnect is off on purpose.
- `gs-uplink.service` (`/opt/gs-battery/gs-uplink.sh`) checks every 20 s while `wlan0` is down. For the first known network in range it picks the strongest access point (2.4 GHz preferred), ties the client to it, moves `BaitBoat` to the same channel if needed (its clients drop for about 10 s), then joins. It does not switch networks while connected.
- Tested: channel mismatch fixed and joined in 30 s; after a reboot everything came back and the Pi was online through the phone 40 s after boot.
- Tested without the Ethernet cable: the Pi booted with the phone's hotspot off and served `BaitBoat` about 17 s into boot; when the hotspot was switched on it was on channel 1 (channel 6 an hour earlier), and the watcher moved `BaitBoat` and joined within 6 s. The spare phone had internet, and lost it when the primary phone's mobile data was switched off.
- With the Ethernet cable plugged in, internet goes through the cable (it has the lower route metric), not the phone.

To add a network: `sudo nmcli con add type wifi ifname wlan0 con-name uplink-3-NAME ssid "SSID" wifi-sec.key-mgmt wpa-psk wifi-sec.psk "PASSWORD" autoconnect no ipv4.route-metric 600 ipv6.method disabled`. The watcher picks it up at its next check.

`ground-station/radio_status.py` reads both radios' signal and error counters without restarting the router (run with `sudo python3`; telemetry pauses about 6 s).

## Read-only card (since 2026-12-11)

The root filesystem runs as a RAM overlay (`overlayroot=tmpfs`) and `/boot/firmware` is mounted read-only, so the Pi can lose power at any time. Everything written after boot (logs, the hotspot channel the watcher picks, any edit) lives in RAM and is gone at the next boot.

To change anything permanently:

```
sudo raspi-config nonint do_overlayfs 1 && sudo reboot     # writable again
# ... make the change ...
sudo raspi-config nonint do_overlayfs 0 && sudo reboot     # read-only again
```

Check the mode with `findmnt -n -o FSTYPE /` (`overlay` = read-only mode, `ext4` = writable).

- The apt, man-db, dpkg-backup, e2scrub and fstrim timers are disabled.
- `systemd-remount-fs.service` shows as failed in read-only mode; the system and all four ground-station services run normally with it.
- The log only covers the current boot.

## Still to do

- Range test with the radio on a pole.
- Find the source of the high noise at the boat radio (65 to 77 against 28 to 31 at the ground radio).
- Calibrate the battery percentage against one full run-down (on 2026-12-11 the cells went from 8.07 V to 7.15 V in about four hours at 4 to 6 W).
- Keep the 1 W radio at least 0.5 m from the Pi.
