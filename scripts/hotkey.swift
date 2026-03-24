// mail2obsidian global hotkey listener
// Registers Cmd+Shift+E and runs the mail2obsidian shortcut
// Runs as a background agent (no dock icon)

import Cocoa
import Carbon

class HotkeyApp: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        registerHotkey()
        NSLog("mail2obsidian: Hotkey Cmd+Shift+E registered. Listening...")
    }

    func registerHotkey() {
        // Cmd+Shift+E: keycode 14 = 'E', modifiers = cmd+shift
        var hotkeyRef: EventHotKeyRef?
        let hotkeyID = EventHotKeyID(signature: OSType(0x4D324F), id: 1) // "M2O"
        let modifiers: UInt32 = UInt32(cmdKey | shiftKey)

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                       eventKind: UInt32(kEventHotKeyPressed))

        let handler: EventHandlerUPP = { _, event, _ -> OSStatus in
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            task.arguments = [
                NSHomeDirectory() + "/Documents/Software_Tools/mail2obsidian/scripts/mail2obsidian.applescript"
            ]
            try? task.run()
            return noErr
        }

        InstallEventHandler(GetApplicationEventTarget(), handler, 1, &eventType, nil, nil)
        RegisterEventHotKey(14, modifiers, hotkeyID, GetApplicationEventTarget(), 0, &hotkeyRef)
    }
}

let app = NSApplication.shared
let delegate = HotkeyApp()
app.delegate = delegate
app.setActivationPolicy(.accessory) // No dock icon
app.run()
