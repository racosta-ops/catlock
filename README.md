<center><img src="assets/logo.png" width="160" alt="catlock logo: a sleeping cat shaped like a padlock"></center>

# catlock

Double-tap **Esc** to lock the keyboard. Double-tap **Esc** again to unlock it.
For people whose cat walks on the keyboard.

The mouse keeps working, and a notification shows "Locked" or "Unlocked".

| | Linux | macOS |
|---|---|---|
| Works on | systemd distros, Wayland or X11 | macOS 11 or later, Intel and Apple Silicon (M1 and up) |
| Locks | all keyboards, or only the one you name | all keyboards |
| Status | tested on Ubuntu 26.04 | builds, starts and passes logic tests on both chips in CI; **locking not yet tested on a real Mac** |

**[Download for Mac (.dmg)](https://github.com/racosta-ops/catlock/releases/latest/download/catlock.dmg)** · [Install on Linux](#linux)

## Install

### Linux

Needs `python3-evdev` (`sudo apt install python3-evdev`).

```sh
git clone https://github.com/racosta-ops/catlock.git && cd catlock
sudo linux/install.sh            # every keyboard
sudo linux/install.sh Razer      # only devices with "Razer" in the name
```

To see device names: `grep Name /proc/bus/input/devices`

Settings are in `/etc/catlock.conf`. After a change: `sudo systemctl restart catlock`

### macOS

1. Download [**catlock.dmg**](https://github.com/racosta-ops/catlock/releases/latest/download/catlock.dmg). One file covers Intel and Apple Silicon.
2. Open it and drag **catlock** to **Applications**.
3. Open catlock. macOS blocks it the first time because it is not signed with a paid Apple developer certificate. Go to System Settings > Privacy & Security, scroll down and click **Open Anyway**. On macOS 14 or older you can right-click the app and choose **Open** instead.
4. Turn on **catlock** in System Settings > Privacy & Security > Accessibility. It starts working within a few seconds.

catlock lives in the menu bar. Its menu can lock, unlock, quit, and turn on **Open at Login** (macOS 13 or later; on older versions add it in System Preferences > Users & Groups > Login Items).

After an update, macOS may ignore the old permission. Remove catlock from the Accessibility list and allow it again.

To build it yourself instead (needs `xcode-select --install`, no `sudo`): `macos/install.sh`

## Stuck locked?

- **Linux:** unplug the keyboard and plug it back in, or run `sudo systemctl restart catlock` over SSH.
- **macOS:** click the lock icon in the menu bar and choose **Unlock Keyboard** or **Quit catlock**.

## Limits

- Both Esc presses reach the active app when you lock. They are blocked when you unlock.
- The two presses must be within 0.4 seconds, with no other key held.
- The power button and Touch ID are not blocked.
- **Linux:** a keyboard plugged in after catlock starts is not picked up until you restart the service.
- **macOS:** while a password field is active, macOS hides key presses from catlock, so the lock does not apply there. Caps Lock may still toggle.

## Uninstall

```sh
sudo linux/uninstall.sh
```

macOS: turn off **Open at Login**, quit catlock from its menu, then move it from Applications to the Trash.

## How it works

- **Linux:** a small Python service reads the keyboard through evdev and takes an exclusive grab to lock it.
- **macOS:** a small Swift menu bar app uses a `CGEventTap` that drops key events while locked.

Neither one records or sends what you type. If the program stops, the keyboard unlocks.
