import Foundation
import OSLog

public enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "apero.IIP505"

    public static let network = Logger(subsystem: subsystem, category: "network")
    public static let app = Logger(subsystem: subsystem, category: "app")
    public static let ui = Logger(subsystem: subsystem, category: "ui")
}
