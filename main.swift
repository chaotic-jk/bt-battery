import AppKit
import IOKit

struct BTDevice {
    let name: String
    let percent: Int
}

// Názvy spárovaných zariadení podľa MAC adresy (beží ~1 s, volať na pozadí)
func loadPairedNames() -> [String: String] {
    var map: [String: String] = [:]
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
    task.arguments = ["SPBluetoothDataType", "-json"]
    let pipe = Pipe()
    task.standardOutput = pipe
    task.standardError = Pipe()
    do {
        try task.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let sections = root["SPBluetoothDataType"] as? [[String: Any]] else { return map }
        for section in sections {
            for key in ["device_connected", "device_not_connected"] {
                guard let devices = section[key] as? [[String: Any]] else { continue }
                for dev in devices {
                    for (name, info) in dev {
                        if let d = info as? [String: Any],
                           let addr = d["device_address"] as? String {
                            map[addr.lowercased()] = name
                        }
                    }
                }
            }
        }
    } catch {}
    return map
}

func readDevices(names: [String: String]) -> [BTDevice] {
    var out: [BTDevice] = []
    var iterator: io_iterator_t = 0
    let matching = IOServiceMatching("AppleDeviceManagementHIDEventService")
    guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else {
        return out
    }
    defer { IOObjectRelease(iterator) }

    while case let entry = IOIteratorNext(iterator), entry != 0 {
        defer { IOObjectRelease(entry) }
        var propsRef: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(entry, &propsRef, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let props = propsRef?.takeRetainedValue() as? [String: Any] else { continue }

        // ioreg má adresu s pomlčkami, system_profiler s dvojbodkami
        let address = (props["DeviceAddress"] as? String)?
            .lowercased()
            .replacingOccurrences(of: "-", with: ":") ?? ""
        let product = props["Product"] as? String ?? ""
        let name = names[address] ?? (product.isEmpty ? "Zariadenie" : product)

        if let p = props["BatteryPercent"] as? Int {
            out.append(BTDevice(name: name, percent: p))
        }
        for (key, suffix) in [("BatteryPercentLeft", " Ľ"),
                              ("BatteryPercentRight", " P"),
                              ("BatteryPercentCase", " puzdro")] {
            if let p = props[key] as? Int, p > 0 {
                out.append(BTDevice(name: name + suffix, percent: p))
            }
        }
    }
    return out.sorted { $0.name < $1.name }
}

func emoji(for name: String) -> String {
    let n = name.lowercased()
    if n.contains("mouse") || n.contains("myš") { return "🖱️" }
    if n.contains("keyboard") || n.contains("kláves") { return "⌨️" }
    if n.contains("airpod") || n.contains("pods") || n.contains("head") || n.contains("slúchad") { return "🎧" }
    if n.contains("trackpad") { return "🟦" }
    return "🔋"
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    var timer: Timer?
    var names: [String: String] = [:]

    func applicationDidFinishLaunching(_ notification: Notification) {
        menu.delegate = self
        statusItem.menu = menu
        statusItem.button?.title = "🔋 …"
        reloadNames()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func menuWillOpen(_ menu: NSMenu) {
        refresh()
    }

    func reloadNames() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let map = loadPairedNames()
            DispatchQueue.main.async {
                self?.names = map
                self?.refresh()
            }
        }
    }

    func refresh() {
        let devices = readDevices(names: names)

        // nové zariadenie bez známeho názvu → obnov mapu názvov
        if devices.contains(where: { $0.name == "Zariadenie" }), !names.isEmpty {
            reloadNames()
        }

        if devices.isEmpty {
            statusItem.button?.title = "🔋 –"
        } else {
            statusItem.button?.title = devices
                .map { "\(emoji(for: $0.name)) \($0.percent)%" }
                .joined(separator: "  ")
        }

        menu.removeAllItems()
        if devices.isEmpty {
            let item = NSMenuItem(title: "Žiadne pripojené zariadenie s batériou", action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        } else {
            for d in devices {
                let item = NSMenuItem(title: "\(emoji(for: d.name)) \(d.name) — \(d.percent) %", action: nil, keyEquivalent: "")
                item.isEnabled = false
                menu.addItem(item)
            }
        }
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Ukončiť", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
