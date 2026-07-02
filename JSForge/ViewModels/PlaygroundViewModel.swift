import Foundation
import Combine

@MainActor
final class PlaygroundViewModel: ObservableObject {
    @Published var code: String = JSSnippet.builtIn[0].code
    @Published var output: [ConsoleMessage] = []
    @Published var isRunning = false
    @Published var executionTimeMs: Double = 0
    @Published var returnValue: String? = nil
    @Published var snippets: [JSSnippet] = JSSnippet.builtIn
    @Published var selectedCategory: SnippetCategory? = nil
    @Published var isSaveSheetPresented = false
    @Published var newSnippetName = ""
    @Published var selectedSnippet: JSSnippet? = nil

    private let engine = JSEngineService()
    private let storageKey = "jsforge.playground.snippets"

    init() {
        loadUserSnippets()
    }

    var filteredSnippets: [JSSnippet] {
        if let cat = selectedCategory {
            return snippets.filter { $0.category == cat }
        }
        return snippets
    }

    func run() {
        guard !isRunning else { return }
        isRunning = true
        output = []
        returnValue = nil

        let codeToRun = code
        let engine = self.engine
        Task.detached(priority: .userInitiated) { [weak self] in
            let result = engine.execute(code: codeToRun)
            let captured = engine.flushMessages()
            let allMessages = result.messages + captured
            await MainActor.run {
                self?.output = allMessages
                self?.executionTimeMs = result.executionTimeMs
                self?.returnValue = result.returnValue
                if let ret = result.returnValue {
                    self?.output.append(ConsoleMessage(level: .result, text: "← \(ret)"))
                }
                self?.isRunning = false
            }
        }
    }

    func loadSnippet(_ snippet: JSSnippet) {
        code = snippet.code
        selectedSnippet = snippet
        output = []
        returnValue = nil
    }

    func saveCurrentSnippet(name: String, category: SnippetCategory) {
        let snippet = JSSnippet(name: name, code: code, category: category)
        snippets.append(snippet)
        persistUserSnippets()
        newSnippetName = ""
    }

    func deleteSnippet(_ snippet: JSSnippet) {
        if JSSnippet.builtIn.contains(where: { $0.id == snippet.id }) { return }
        snippets.removeAll { $0.id == snippet.id }
        persistUserSnippets()
    }

    func toggleFavorite(_ snippet: JSSnippet) {
        if let idx = snippets.firstIndex(where: { $0.id == snippet.id }) {
            snippets[idx].isFavorite.toggle()
            persistUserSnippets()
        }
    }

    func clearOutput() {
        output = []
        returnValue = nil
        executionTimeMs = 0
    }

    func resetContext() {
        engine.resetContext()
        output = [ConsoleMessage(level: .info, text: "Context reset — all variables cleared")]
    }

    // MARK: - Persistence

    private func loadUserSnippets() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([JSSnippet].self, from: data)
        else { return }
        // Merge: builtIn first, then user snippets (no duplicates)
        let builtInIds = Set(JSSnippet.builtIn.map(\.id))
        let userOnly = saved.filter { !builtInIds.contains($0.id) }
        snippets = JSSnippet.builtIn + userOnly
    }

    private func persistUserSnippets() {
        let builtInIds = Set(JSSnippet.builtIn.map(\.id))
        let userOnly = snippets.filter { !builtInIds.contains($0.id) }
        if let data = try? JSONEncoder().encode(userOnly) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
