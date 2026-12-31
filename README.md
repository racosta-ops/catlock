# catlock

Double-tap **Esc** to lock the keyboard. Double-tap **Esc** again to unlock it.
For people whose cat walks on the keyboard.

The mouse keeps working, and a notification shows "Locked" or "Unlocked".

| | Linux | macOS |
|---|---|---|
| Works on | systemd distros, Wayland or X11 | macOS 11 or later, Intel and Apple Silicon (M1 and up) |
| Locks | all keyboards, or only the one you name | all keyboards |
| Status | tested on Ubuntu 26.04 | builds and passes logic tests on both chips in CI; **locking not yet tested on a real Mac** |

## Install

```sh
git clone https://github.com/racosta-ops/catlock.git
cd catlock
```

### Linux

Needs `python3-evdev` (`sudo apt install python3-evdev`).

```sh
sudo linux/install.sh            # every keyboard
sudo linux/install.sh Razer      # only devices with "Razer" in the name
```

To see device names: `grep Name /proc/bus/input/devices`

Settings are in `/etc/catlock.conf`. After a change: `sudo systemctl restart catlock`

### macOS

Needs the Xcode Command Line Tools (`xcode-select --install`). Do not use `sudo`.

```sh
macos/install.sh
```

Then turn on **catlock** in System Settings > Privacy & Security > Accessibility.
It starts working within a few seconds.

If you install again after an update, macOS may ignore the old permission.
Remove catlock from that list and allow it again.

## Stuck locked?

- **Linux:** unplug the keyboard and plug it back in, or run `sudo systemctl restart catlock` over SSH.
- **macOS:** use the mouse to force quit `catlock` in Activity Monitor. It restarts unlocked.

## Limits

- Both Esc presses reach the active app when you lock. They are blocked when you unlock.
- The two presses must be within 0.4 seconds, with no other key held.
- The power button and Touch ID are not blocked.
- **Linux:** a keyboard plugged in after catlock starts is not picked up until you restart the service.
- **macOS:** while a password field is active, macOS hides key presses from catlock, so the lock does not apply there. Caps Lock may still toggle.

## Uninstall

```sh
sudo linux/uninstall.sh   # Linux
macos/uninstall.sh        # macOS
```

## How it works

- **Linux:** a small Python service reads the keyboard through evdev and takes an exclusive grab to lock it.
- **macOS:** a small Swift program uses a `CGEventTap` that drops key events while locked.

Neither one records or sends what you type. If the program stops, the keyboard unlocks.
