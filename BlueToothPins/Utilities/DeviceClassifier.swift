import Foundation

/// Raw facts about a device used for classification. Kept free of IOBluetooth types so the
/// classifier is easy to reason about and to exercise in isolation.
struct DeviceTraits: Sendable {
    var name: String
    /// 24-bit Bluetooth Class of Device value (0 if unknown).
    var classOfDevice: UInt32
    /// Short profile names advertised via SDP, e.g. "A2DP", "HFP", "HID".
    var profiles: Set<String>
}

/// Infers a `DeviceCategory` from Bluetooth Class of Device, advertised services and the
/// device name. Users can always override the result.
enum DeviceClassifier {
    static func classify(_ traits: DeviceTraits, useNameHints: Bool) -> DeviceCategory {
        if useNameHints, let byName = category(fromName: traits.name) {
            return byName
        }
        if let byClass = category(fromClassOfDevice: traits.classOfDevice, profiles: traits.profiles) {
            return byClass
        }
        if traits.profiles.contains("A2DP") {
            return traits.profiles.contains("HFP") || traits.profiles.contains("HSP") ? .headset : .speaker
        }
        return .generic
    }

    // MARK: Name hints

    /// Ordered from most to least specific; the first match wins.
    private static let nameHints: [(DeviceCategory, [String])] = [
        (.headphones, ["airpods max", "beats studio pro", "beats solo", "wh-1000", "wh-ch", "quietcomfort 45",
                       "quietcomfort ultra headphones", "qc45", "qc35", "headphones", "momentum 4", "px7", "bose 700"]),
        (.earbuds, ["airpods", "buds", "earbuds", "wf-", "powerbeats", "beats fit", "beats studio buds",
                    "jabra elite", "earfun", "ear (", "quietcomfort earbuds", "momentum true wireless"]),
        (.headset, ["headset", "hands-free", "handsfree", "evolve", "voyager", "h800", "zone wireless"]),
        (.controller, ["controller", "dualsense", "dualshock", "xbox", "gamepad", "joy-con", "8bitdo", "joystick"]),
        (.keyboard, ["keyboard", "keys", "mx mechanical", "k380", "k780"]),
        (.mouse, ["mouse", "trackpad", "mx master", "mx anywhere", "trackball"]),
        (.webcam, ["webcam", "web cam", "camera", "facecam", "brio", "kiyo", "obsbot", "insta360 link"]),
        // Before speakers, so e.g. "WiiM Amp" isn't caught by a looser speaker hint.
        (.amplifier, ["amplifier", " amp", "receiver", "wiim", "arylic", "marantz",
                      "yamaha r-n", "cambridge audio", "nad c"]),
        (.speaker, ["speaker", "soundlink", "homepod", "sonos", "boom", "flip", "charge", "pulse", "soundbar",
                    "soundcore", "bravia theatre", "srs-", "beats pill", "megaboom", "wonderboom", "go 3", "go 4"]),
        // Last, so audio names containing "phone" (e.g. "headphones") are matched above first.
        (.phone, ["iphone", "ipad", "smartphone", "galaxy s", "galaxy z", "galaxy a", "galaxy tab", "pixel",
                  "oneplus", "xperia", "android", "tablet", " phone", "’s phone", "'s phone"]),
    ]

    static func category(fromName name: String) -> DeviceCategory? {
        let lowered = name.lowercased()
        for (category, hints) in nameHints where hints.contains(where: lowered.contains) {
            return category
        }
        return nil
    }

    // MARK: Class of Device

    /// Interprets the Bluetooth Class of Device field (Assigned Numbers, "Baseband").
    static func category(fromClassOfDevice cod: UInt32, profiles: Set<String>) -> DeviceCategory? {
        guard cod != 0 else { return nil }
        let major = (cod >> 8) & 0x1F
        let minor = (cod >> 2) & 0x3F

        switch major {
        case 0x02: // Phone (cellular, cordless, smartphone)
            return .phone
        case 0x01: // Computer — handheld, palm-size and tablet minors
            return [0x04, 0x05, 0x07].contains(minor) ? .phone : nil
        case 0x04: // Audio/Video
            switch minor {
            case 0x01, 0x02: return .headset          // Wearable headset, hands-free
            case 0x06: return profiles.contains("HFP") ? .headset : .headphones
            case 0x05, 0x07, 0x08: return .speaker     // Loudspeaker, portable, car audio
            case 0x0A: return .amplifier               // HiFi audio device (amplifiers, receivers)
            case 0x04: return .headset                 // Microphone
            case 0x0C, 0x0D, 0x10: return .webcam      // Camcorder, video camera, video conferencing
            default: return nil
            }
        case 0x06: // Imaging — minor bit 3 (CoD bit 5) marks a camera
            return minor & 0x08 != 0 ? .webcam : nil
        case 0x05: // Peripheral
            let kind = (minor >> 4) & 0x03
            let subtype = minor & 0x0F
            if subtype == 0x01 || subtype == 0x02 { return .controller } // Joystick, gamepad
            switch kind {
            case 0x01: return .keyboard
            case 0x02: return .mouse
            case 0x03: return .keyboard // Combo keyboard/pointing device
            default: return nil
            }
        case 0x08: // Toy
            return minor == 0x05 ? .controller : nil
        default:
            return nil
        }
    }

    /// Human-readable description of the Class of Device, for the info panel.
    static func describe(classOfDevice cod: UInt32) -> String? {
        guard cod != 0 else { return nil }
        let major = (cod >> 8) & 0x1F
        let names: [UInt32: String] = [
            0x01: "Computer", 0x02: "Phone", 0x03: "Network Access Point", 0x04: "Audio/Video",
            0x05: "Peripheral", 0x06: "Imaging", 0x07: "Wearable", 0x08: "Toy", 0x09: "Health",
        ]
        let majorName = names[major] ?? "Uncategorized"
        return "\(majorName) (0x\(String(cod, radix: 16, uppercase: true)))"
    }

    // MARK: Manufacturer

    /// Bluetooth SIG company identifiers for common accessory makers (Device ID profile, source 1).
    private static let bluetoothVendors: [Int: String] = [
        0x004C: "Apple", 0x0006: "Microsoft", 0x009E: "Bose", 0x0057: "Harman (JBL)", 0x0075: "Samsung",
        0x0067: "GN Audio (Jabra)", 0x0082: "Sennheiser", 0x012D: "Sony", 0x01DA: "Logitech",
        0x0310: "SteelSeries", 0x0553: "Nintendo", 0x00E0: "Google", 0x038F: "Xiaomi", 0x02D0: "Anker",
    ]

    /// USB-IF vendor identifiers (Device ID profile, source 2).
    private static let usbVendors: [Int: String] = [
        0x05AC: "Apple", 0x045E: "Microsoft", 0x046D: "Logitech", 0x054C: "Sony", 0x057E: "Nintendo",
        0x1038: "SteelSeries", 0x0B05: "ASUS", 0x1532: "Razer", 0x2DC8: "8BitDo", 0x05A7: "Bose",
    ]

    static func manufacturer(vendorID: Int, source: Int) -> String? {
        source == 2 ? usbVendors[vendorID] : bluetoothVendors[vendorID]
    }

    /// Fallback guess from the device name when no Device ID record is available.
    static func manufacturer(fromName name: String) -> String? {
        let lowered = name.lowercased()
        let hints: [(String, [String])] = [
            ("Apple", ["airpods", "magic keyboard", "magic mouse", "magic trackpad", "homepod"]),
            ("Beats", ["beats"]), ("Bose", ["bose", "soundlink", "quietcomfort"]),
            ("Sony", ["wh-", "wf-", "srs-", "dualsense", "dualshock"]), ("JBL", ["jbl"]),
            ("Logitech", ["logi", "mx master", "mx keys", "mx anywhere"]), ("Microsoft", ["xbox", "surface"]),
            ("Sennheiser", ["sennheiser", "momentum"]), ("Jabra", ["jabra"]), ("Samsung", ["galaxy buds"]),
            ("Nintendo", ["joy-con", "pro controller"]), ("Ultimate Ears", ["boom", "wonderboom"]),
        ]
        return hints.first { $0.1.contains(where: lowered.contains) }?.0
    }
}
