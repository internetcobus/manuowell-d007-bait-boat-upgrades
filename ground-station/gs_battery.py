#!/usr/bin/env python3
"""Ground-station battery monitor for the bait boat bridge Pi.

- Reads the UPS HAT's INA219 (I2C 0x42) for voltage and current.
- Serves a status page on port 80 (and JSON at /api/status).
- Reports the HAT to the ground stations as the boat's second battery
  (BATTERY_STATUS id 1; QGroundControl shows it as "Battery 2") and sends a
  low-battery STATUSTEXT. Both go through mavlink-router as system 1,
  component 191; the router blocks that component on the radio, so nothing
  goes over the air.

Standard library only.
"""
import fcntl, json, os, socket, struct, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

I2C_DEV, I2C_ADDR, I2C_SLAVE = "/dev/i2c-1", 0x42, 0x0703
SHUNT_OHMS = 0.1            # Waveshare UPS HAT layout (not confirmed for this board)
V_EMPTY, V_FULL = 6.0, 8.4  # 2 x 18650 in series
WARN_PCT, CRIT_PCT = 20, 10
WARN_REPEAT_S, CRIT_REPEAT_S = 300, 120
ROUTER = ("127.0.0.1", 14600)
SYSID, COMPID = 1, 191      # MAV_COMP_ID_ONBOARD_COMPUTER
BATTERY_ID = 1              # shown as "Battery 2" in QGroundControl
BOAT_TIMEOUT_S = 5

state = {"volts": None, "amps": None, "pct": None, "error": None,
         "boat_last": 0.0, "boat_msgs": 0, "last_warning": None, "started": time.time()}
lock = threading.Lock()


# ---------- INA219 ----------
def ina_read(fd, reg):
    os.write(fd, bytes([reg]))
    hi, lo = os.read(fd, 2)
    return (hi << 8) | lo


def read_battery():
    fd = os.open(I2C_DEV, os.O_RDWR)
    try:
        fcntl.ioctl(fd, I2C_SLAVE, I2C_ADDR)
        bus = ina_read(fd, 0x02)
        shunt = ina_read(fd, 0x01)
    finally:
        os.close(fd)
    if shunt > 32767:
        shunt -= 65536
    volts = (bus >> 3) * 0.004
    amps = shunt * 10e-6 / SHUNT_OHMS      # positive = charging, negative = discharging
    return volts, amps


# ---------- MAVLink 2 (just enough to send two messages) ----------
def x25(data):
    crc = 0xFFFF
    for b in data:
        tmp = b ^ (crc & 0xFF)
        tmp = (tmp ^ (tmp << 4)) & 0xFF
        crc = ((crc >> 8) ^ (tmp << 8) ^ (tmp << 3) ^ (tmp >> 4)) & 0xFFFF
    return crc


_seq = 0


def mav_pack(msgid, payload, crc_extra):
    global _seq
    payload = payload.rstrip(b"\x00") or b"\x00"       # MAVLink 2 payload truncation
    head = struct.pack("<BBBBBBBHB", 0xFD, len(payload), 0, 0, _seq, SYSID, COMPID,
                       msgid & 0xFFFF, msgid >> 16)
    _seq = (_seq + 1) & 0xFF
    crc = x25(head[1:] + payload + bytes([crc_extra]))
    return head + payload + struct.pack("<H", crc)


def heartbeat():
    # custom_mode, type 18 (onboard controller), autopilot 8 (invalid), base_mode, status 4 (active), version 3
    return mav_pack(0, struct.pack("<IBBBBB", 0, 18, 8, 0, 4, 3), 50)


def battery_status(volts, amps, pct):
    # battery id 1 = the boat's "second battery" in the ground station (0 is the boat's own pack)
    cells = [min(65534, int(round(volts * 1000)))] + [0xFFFF] * 9      # whole pack in cell 0, mV
    current_ca = max(0, int(round(-amps * 100)))                        # cA, positive = discharging
    payload = struct.pack("<iih10HhBBBb", -1, -1, 32767, *cells, current_ca,
                          BATTERY_ID, 0, 3, int(round(pct)))             # function unknown, type Li-ion
    return mav_pack(147, payload, 154)


def statustext(severity, text):
    return mav_pack(253, struct.pack("<B50s", severity, text.encode()[:50]), 83)


sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.settimeout(1.0)


def send(pkt):
    try:
        sock.sendto(pkt, ROUTER)
    except OSError:
        pass


def notify(severity, text):
    send(statustext(severity, text))
    with lock:
        state["last_warning"] = {"text": text, "at": time.time()}


# ---------- threads ----------
def mav_rx():
    """Watch the stream from the router for the boat's heartbeat."""
    while True:
        try:
            data, _ = sock.recvfrom(2048)
        except (socket.timeout, OSError):
            continue
        if len(data) >= 10 and data[0] == 0xFD:
            sysid, compid, msgid = data[5], data[6], data[7] | (data[8] << 8) | (data[9] << 16)
        elif len(data) >= 6 and data[0] == 0xFE:
            sysid, compid, msgid = data[3], data[4], data[5]
        else:
            continue
        if sysid == SYSID and compid == 1:
            with lock:
                state["boat_msgs"] += 1
                if msgid == 0:
                    state["boat_last"] = time.time()


def monitor():
    samples = []
    last_sent = 0.0
    level = 0                               # 0 ok, 1 warning, 2 critical
    while True:
        send(heartbeat())
        try:
            v, a = read_battery()
            samples.append(v)
            del samples[:-30]               # about 30 s of smoothing
            vavg = sum(samples) / len(samples)
            pct = max(0.0, min(100.0, (vavg - V_EMPTY) / (V_FULL - V_EMPTY) * 100))
            with lock:
                state.update(volts=v, amps=a, pct=pct, error=None)
            send(battery_status(vavg, a, pct))
            charging = a > 0.05
            new = 0 if charging else 2 if pct <= CRIT_PCT else 1 if pct <= WARN_PCT else 0
            if new == 0 and level and pct < WARN_PCT + 3 and not charging:
                new = level                 # hysteresis: stay warned until clearly above
            now = time.time()
            repeat = CRIT_REPEAT_S if new == 2 else WARN_REPEAT_S
            if len(samples) >= 10 and new and (new > level or now - last_sent >= repeat):
                if new == 2:
                    notify(2, "Ground station battery CRITICAL %d%%" % pct)
                else:
                    notify(4, "Ground station battery low %d%%" % pct)
                last_sent = now
            level = new
        except OSError as e:
            with lock:
                state["error"] = "Battery HAT not readable: %s" % e
        time.sleep(1)


# ---------- web ----------
def snapshot():
    with lock:
        s = dict(state)
    now = time.time()
    age = now - s["boat_last"] if s["boat_last"] else None
    amps = s["amps"]
    return {
        "volts": None if s["volts"] is None else round(s["volts"], 2),
        "amps": None if amps is None else round(amps, 2),
        "watts": None if amps is None else round(abs(amps) * s["volts"], 1),
        "percent": None if s["pct"] is None else round(s["pct"]),
        "charging": None if amps is None else amps > 0.05,
        "error": s["error"],
        "boat_connected": age is not None and age < BOAT_TIMEOUT_S,
        "boat_heartbeat_age_s": None if age is None else round(age, 1),
        "last_warning": s["last_warning"] and {
            "text": s["last_warning"]["text"],
            "seconds_ago": round(now - s["last_warning"]["at"])},
        "uptime_s": round(now - s["started"]),
        "warn_percent": WARN_PCT, "critical_percent": CRIT_PCT,
    }


PAGE = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "page.html"), "rb").read()


class Handler(BaseHTTPRequestHandler):
    def _send(self, code, ctype, body):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/api/status":
            self._send(200, "application/json", json.dumps(snapshot()).encode())
        elif self.path in ("/", "/index.html"):
            self._send(200, "text/html; charset=utf-8", PAGE)
        else:
            self._send(404, "text/plain", b"not found")

    def do_POST(self):
        if self.path == "/api/test":
            notify(4, "Ground station battery test message")
            self._send(200, "application/json", b'{"sent": true}')
        else:
            self._send(404, "text/plain", b"not found")

    def log_message(self, *a):
        pass


if __name__ == "__main__":
    threading.Thread(target=mav_rx, daemon=True).start()
    threading.Thread(target=monitor, daemon=True).start()
    ThreadingHTTPServer(("0.0.0.0", 80), Handler).serve_forever()
