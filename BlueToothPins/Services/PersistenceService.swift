import Foundation
import OSLog

/// Stores per-device configuration as JSON in Application Support.
///
/// A small Codable file is used rather than a database: the data set is tiny (one record per
/// device), it is always loaded in full, and it must survive devices being unpaired or out of
/// range — configurations are keyed by address and never pruned automatically.
final class PersistenceService {
    private let fileURL: URL
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "BlueToothPins", category: "Persistence")

    init() {
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                 appropriateFor: nil, create: true))
            ?? FileManager.default.temporaryDirectory
        let directory = base.appending(path: "BlueToothPins", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appending(path: "Devices.json")
    }

    func load() -> [String: DeviceConfiguration] {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        do {
            let list = try JSONDecoder().decode([DeviceConfiguration].self, from: data)
            return Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        } catch {
            logger.error("Could not decode device configurations: \(error.localizedDescription)")
            return [:]
        }
    }

    func save(_ configurations: [String: DeviceConfiguration]) {
        let list = configurations.values.sorted { $0.id < $1.id }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(list).write(to: fileURL, options: .atomic)
        } catch {
            logger.error("Could not save device configurations: \(error.localizedDescription)")
        }
    }
}
