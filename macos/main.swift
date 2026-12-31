// Double-tap Esc to lock/unlock the keyboard on macOS.
// If this process dies its event tap goes with it, so the keyboard unlocks.
import AppKit
import ApplicationServices
import ServiceManagement

let escKey: Int64 = 53
let window = 0.4   // max seconds between the two Esc presses
let stale = 10.0   // forget a held key after this long, in case its key-up was missed

struct DoubleEsc {
    var last: Double?
    var pending = false
    var down: [Int64: Double] = [:]

    /// Returns true once a clean double tap is done and all keys are up.
    mutating func key(_ code: Int64, isDown: Bool, isRepeat: Bool = false,
                      modifiers: Bool = false, at t: Double) -> Bool {
        if isDown {
            if isRepeat {
                if down[code] != nil { down[code] = t }
                return false
            }
            down = down.filter { t - $0.value < stale }
            let alone = down.isEmpty && !modifiers
            down[code] = t
            if code != escKey || !alone {
                last = nil
                pending = false
            } else if let l = last, t - l <= window {
                last = nil
                pending = true
            } else {
                last = t
            }
            return false
        }
        down[code] = nil
        if pending && down.isEmpty {
            pending = false
            return true
        }
        return false
    }

    /// A modifier was pressed: whatever was in progress is not a clean double tap.
    mutating func interrupt() {
        last = nil
        pending = false
    }
}

func selftest() {
    typealias E = (Int64, Bool, Double)
    func toggles(_ events: [E]) -> Int {
        var d = DoubleEsc()
        return events.filter { d.key($0.0, isDown: $0.1, at: $0.2) }.count
    }
    func check(_ ok: Bool, _ name: String) {
        print(ok ? "ok   \(name)" : "FAIL \(name)")
        if !ok { exit(1) }
    }
    let tap: [E] = [(53, true, 0), (53, false, 0.05), (53, true, 0.2), (53, false, 0.25)]
    check(toggles(tap) == 1, "double tap")
    check(toggles([(53, true, 0), (53, false, 0.05), (53, true, 0.9), (53, false, 0.95)]) == 0, "too slow")
    check(toggles([(53, true, 0), (53, false, 0.05), (0, true, 0.1), (0, false, 0.15),
                   (53, true, 0.2), (53, false, 0.25)]) == 0, "key between")
    check(toggles([(0, true, 0)] + tap.map { ($0.0, $0.1, $0.2 + 0.1) }) == 0, "other key held")
    check(toggles(tap + tap.map { ($0.0, $0.1, $0.2 + 2) }) == 2, "lock then unlock")
    check(toggles([(0, true, 0)] + tap.map { ($0.0, $0.1, $0.2 + 11) }) == 1, "missed key-up expires")
    var d = DoubleEsc()
    _ = d.key(53, isDown: true, at: 0)
    _ = d.key(53, isDown: true, isRepeat: true, at: 0.3)
    check(!d.key(53, isDown: false, at: 0.4), "held Esc")
    check(!hasModifiers(.maskAlphaShift), "Caps Lock is ignored")
    check(hasModifiers(.maskCommand), "Cmd is a modifier")
}

func hasModifiers(_ flags: CGEventFlags) -> Bool {
    !flags.intersection([.maskCommand, .maskShift, .maskControl, .maskAlternate]).isEmpty
}

func notify(_ text: String) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
    p.arguments = ["-e", "display notification \"\(text)\" with title \"Keyboard\""]
    try? p.run()
}

/// Menu bar icon. The mouse still works while locked, so this is also a way out.
final class Menu: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var item: NSStatusItem?
    let toggleItem = NSMenuItem(title: "", action: #selector(toggle), keyEquivalent: "")
    let loginItem = NSMenuItem(title: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        self.item = item
        let m = NSMenu()
        m.delegate = self
        m.addItem(toggleItem)
        if #available(macOS 13, *) { m.addItem(loginItem) }
        m.addItem(.separator())
        let quit = NSMenuItem(title: "Quit catlock", action: #selector(quit), keyEquivalent: "")
        m.addItem(quit)
        for i in [toggleItem, loginItem, quit] { i.target = self }
        item.menu = m
        refresh()

        // Ask once, then wait for the user to allow it in System Settings
        if AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) {
            startTap()
            return
        }
        print("waiting for Accessibility permission")
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { timer in
            guard AXIsProcessTrusted() else { return }
            timer.invalidate()
            startTap()
        }
    }

    func refresh() {
        toggleItem.title = tap == nil ? "Allow in Accessibility Settings…"
            : locked ? "Unlock Keyboard" : "Lock Keyboard (Esc Esc)"
        item?.button?.image = NSImage(systemSymbolName: locked ? "lock.fill" : "keyboard",
                                      accessibilityDescription: locked ? "Keyboard locked" : "catlock")
    }

    func menuWillOpen(_ menu: NSMenu) {
        if #available(macOS 13, *) {
            loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        }
    }

    @objc func toggle() {
        if tap == nil {
            NSWorkspace.shared.open(URL(string:
                "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
        } else {
            detector = DoubleEsc()
            setLocked(!locked)
        }
    }

    @objc func toggleLogin() {
        guard #available(macOS 13, *) else { return }
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            print("login item: \(error)")
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    @objc func quit() { NSApp.terminate(nil) }
}

let menu = Menu()
var detector = DoubleEsc()
var locked = false
var tap: CFMachPort?

func setLocked(_ on: Bool) {
    locked = on
    menu.refresh()
    notify(on ? "Locked" : "Unlocked")
}

func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
    let pass = Unmanaged.passUnretained(event)
    switch type {
    case .tapDisabledByTimeout, .tapDisabledByUserInput:
        // Permission revoked: get out of the way instead of fighting for the tap
        guard AXIsProcessTrusted(), let tap = tap else { exit(1) }
        detector = DoubleEsc()
        CGEvent.tapEnable(tap: tap, enable: true)
        return pass
    case .keyDown, .keyUp:
        let wasLocked = locked
        if detector.key(event.getIntegerValueField(.keyboardEventKeycode),
                        isDown: type == .keyDown,
                        isRepeat: event.getIntegerValueField(.keyboardEventAutorepeat) != 0,
                        modifiers: hasModifiers(event.flags),
                        at: ProcessInfo.processInfo.systemUptime) {
            setLocked(!locked)
        }
        // The last Esc key-up belongs to the state it started in
        return wasLocked ? nil : pass
    case .flagsChanged:
        if hasModifiers(event.flags) { detector.interrupt() }
        return locked ? nil : pass
    default:
        // System-defined: subtype 8 is media keys; others include mouse buttons
        let media = locked && NSEvent(cgEvent: event)?.subtype.rawValue == 8
        return media ? nil : pass
    }
}

setvbuf(stdout, nil, _IOLBF, 0)
if CommandLine.arguments.contains("--selftest") {
    selftest()
    exit(0)
}

func startTap() {
    let types: [UInt32] = [CGEventType.keyDown.rawValue, CGEventType.keyUp.rawValue,
                           CGEventType.flagsChanged.rawValue, 14 /* NX_SYSDEFINED */]
    let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << CGEventMask($1)) }
    tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                            options: .defaultTap, eventsOfInterest: mask,
                            callback: { _, type, event, _ in handle(type, event) },
                            userInfo: nil)
    guard let port = tap else {
        print("could not create the event tap")
        exit(1)
    }
    CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
    menu.refresh()
    print("running")
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)  // menu bar only, no Dock icon
app.delegate = menu
app.run()
