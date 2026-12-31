#!/usr/bin/python3
"""Double-tap Esc to lock/unlock the keyboard. Runs as root (see catlock.service).

Locking is an exclusive grab, so if this process dies the keyboard unlocks.
"""
import os
import pwd
import selectors
import subprocess
import sys

# Part of the device name to match; empty means every keyboard
KEYBOARD = os.environ.get("CATLOCK_KEYBOARD", "")
# Desktop user who gets the notifications; empty means none
USER = os.environ.get("CATLOCK_USER", "")
KEY_ESC = 1
WINDOW = 0.4        # max seconds between the two Esc presses


class DoubleEsc:
    """feed() returns True once a clean double tap is done and all keys are up."""

    def __init__(self):
        self.last = None
        self.pending = False
        self.down = set()

    def feed(self, code, value, t):
        if value == 1:
            alone = not self.down
            self.down.add(code)
            if code != KEY_ESC or not alone:
                self.last, self.pending = None, False
            elif self.last is not None and t - self.last <= WINDOW:
                self.last, self.pending = None, True
            else:
                self.last = t
        elif value == 0:
            self.down.discard(code)
            # Toggle only with every key released, or the desktop sees a stuck key
            if self.pending and not self.down:
                self.pending = False
                return True
        return False


def notify(text):
    if not USER:
        return
    uid = pwd.getpwnam(USER).pw_uid
    bus = f"DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/{uid}/bus"
    subprocess.Popen(
        ["runuser", "-u", USER, "--", "env", bus, "notify-send",
         "-h", "string:x-canonical-private-synchronous:catlock", "Keyboard", text],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def is_target(name, keys):
    if KEYBOARD:
        return KEYBOARD.lower() in name.lower() and bool(keys)
    return {KEY_ESC, 28, 30} <= set(keys)  # Esc, Enter and A: a real keyboard


def main():
    import evdev
    devs = [d for d in map(evdev.InputDevice, evdev.list_devices())
            if is_target(d.name, d.capabilities().get(evdev.ecodes.EV_KEY, []))]
    if not devs:
        sys.exit("keyboard not found")
    sel = selectors.DefaultSelector()
    for d in devs:
        sel.register(d, selectors.EVENT_READ)
    det, locked = DoubleEsc(), False
    while True:
        for key, _ in sel.select():
            for e in key.fileobj.read():
                if e.type != evdev.ecodes.EV_KEY:
                    continue
                if det.feed(e.code, e.value, e.timestamp()):
                    locked = not locked
                    for d in devs:
                        d.grab() if locked else d.ungrab()
                    notify("Locked" if locked else "Unlocked")


if __name__ == "__main__":
    try:
        main()
    except OSError as err:  # unplugged: exit, systemd restarts us
        sys.exit(str(err))
