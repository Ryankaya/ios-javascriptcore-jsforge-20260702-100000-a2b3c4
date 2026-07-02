import Foundation

enum ConsoleLevel: String, Codable, CaseIterable {
    case log = "log"
    case warn = "warn"
    case error = "error"
    case info = "info"
    case result = "result"
}

struct ConsoleMessage: Identifiable, Equatable {
    let id: UUID
    let level: ConsoleLevel
    let text: String
    let timestamp: Date

    init(level: ConsoleLevel, text: String) {
        self.id = UUID()
        self.level = level
        self.text = text
        self.timestamp = Date()
    }
}
