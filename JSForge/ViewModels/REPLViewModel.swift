import Foundation

struct REPLEntry: Identifiable {
    let id: UUID
    let input: String
    let messages: [ConsoleMessage]
    let returnValue: String?
    let error: String?
    let executionTimeMs: Double

    init(input: String, result: JSExecutionResult) {
        self.id = UUID()
        self.input = input
        self.messages = result.messages
        self.returnValue = result.returnValue
        self.error = result.error
        self.executionTimeMs = result.executionTimeMs
    }
}

@MainActor
final class REPLViewModel: ObservableObject {
    @Published var history: [REPLEntry] = []
    @Published var currentInput: String = ""
    @Published var isBusy = false
    @Published var historyIndex: Int? = nil

    private let engine = JSEngineService()
    private var inputHistory: [String] = []

    var hasHistory: Bool { !history.isEmpty }

    func execute() {
        let input = currentInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty, !isBusy else { return }

        isBusy = true
        inputHistory.append(input)
        historyIndex = nil
        currentInput = ""

        let engine = self.engine
        Task.detached(priority: .userInitiated) { [weak self] in
            let result = engine.execute(code: input)
            let captured = engine.flushMessages()
            let merged = JSExecutionResult(
                messages: result.messages + captured,
                returnValue: result.returnValue,
                error: result.error,
                executionTimeMs: result.executionTimeMs
            )
            let entry = REPLEntry(input: input, result: merged)
            await MainActor.run {
                self?.history.append(entry)
                self?.isBusy = false
            }
        }
    }

    func clearHistory() {
        history = []
        engine.resetContext()
    }

    func navigateHistory(direction: Int) {
        guard !inputHistory.isEmpty else { return }
        if let idx = historyIndex {
            let next = idx - direction
            if next < 0 {
                historyIndex = nil
                currentInput = ""
            } else if next < inputHistory.count {
                historyIndex = next
                currentInput = inputHistory[next]
            }
        } else if direction > 0 {
            historyIndex = inputHistory.count - 1
            currentInput = inputHistory[inputHistory.count - 1]
        }
    }
}
