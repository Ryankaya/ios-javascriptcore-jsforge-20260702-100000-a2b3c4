import SwiftUI

struct PlaygroundView: View {
    @EnvironmentObject var vm: PlaygroundViewModel
    @State private var showSnippets = false
    @State private var showSaveSheet = false
    @State private var saveCategory: SnippetCategory = .basics
    @State private var editorHeight: CGFloat = 260

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                codeEditor
                Divider()
                consolePanel
            }
            .navigationTitle("Playground")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarLeading) {
                    Button { showSnippets = true } label: {
                        Image(systemName: "list.bullet.rectangle")
                    }
                    Button { vm.resetContext() } label: {
                        Image(systemName: "arrow.counterclockwise")
                    }
                    .foregroundColor(.orange)
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { showSaveSheet = true } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .disabled(vm.code.isEmpty)

                    runButton
                }
            }
            .sheet(isPresented: $showSnippets) {
                SnippetLibrarySheet()
                    .environmentObject(vm)
            }
            .sheet(isPresented: $showSaveSheet) {
                SaveSnippetSheet(category: $saveCategory) { name, cat in
                    vm.saveCurrentSnippet(name: name, category: cat)
                    showSaveSheet = false
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private var codeEditor: some View {
        VStack(spacing: 0) {
            HStack {
                Label("JavaScript", systemImage: "curlybraces")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                Spacer()
                if let snippet = vm.selectedSnippet {
                    Text(snippet.name)
                        .font(.caption)
                        .foregroundColor(.accentColor)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color(.tertiarySystemGroupedBackground))

            TextEditor(text: $vm.code)
                .font(.system(.body, design: .monospaced))
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .frame(height: editorHeight)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "line.3.horizontal")
                        .foregroundColor(.secondary.opacity(0.5))
                        .padding(8)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    let newH = editorHeight + value.translation.height
                                    editorHeight = max(100, min(500, newH))
                                }
                        )
                }
        }
    }

    private var consolePanel: some View {
        ConsolePanelView(
            messages: vm.output,
            executionTimeMs: vm.executionTimeMs,
            onClear: { vm.clearOutput() }
        )
    }

    private var runButton: some View {
        Button {
            vm.run()
        } label: {
            if vm.isRunning {
                ProgressView().scaleEffect(0.8)
            } else {
                Image(systemName: "play.fill")
            }
        }
        .disabled(vm.isRunning || vm.code.isEmpty)
        .foregroundColor(vm.isRunning ? .secondary : .green)
    }
}

struct SnippetLibrarySheet: View {
    @EnvironmentObject var vm: PlaygroundViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                CategoryFilterBar(selected: $vm.selectedCategory) { cat in cat.icon }
                    .background(Color(.systemGroupedBackground))

                List {
                    ForEach(vm.filteredSnippets) { snippet in
                        SnippetRow(snippet: snippet)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                vm.loadSnippet(snippet)
                                dismiss()
                            }
                            .swipeActions(edge: .trailing) {
                                if !JSSnippet.builtIn.contains(where: { $0.id == snippet.id }) {
                                    Button(role: .destructive) {
                                        vm.deleteSnippet(snippet)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button {
                                    vm.toggleFavorite(snippet)
                                } label: {
                                    Label(
                                        snippet.isFavorite ? "Unfavorite" : "Favorite",
                                        systemImage: snippet.isFavorite ? "star.slash" : "star"
                                    )
                                }
                                .tint(.yellow)
                            }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Snippets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

struct SnippetRow: View {
    let snippet: JSSnippet

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: snippet.category.icon)
                .font(.title3)
                .foregroundColor(.accentColor)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(snippet.name)
                        .font(.subheadline.bold())
                    if snippet.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundColor(.yellow)
                    }
                }
                Text(snippet.category.rawValue)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 2)
    }
}

struct SaveSnippetSheet: View {
    @Binding var category: SnippetCategory
    let onSave: (String, SnippetCategory) -> Void
    @State private var name = ""
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section("Snippet Name") {
                    TextField("My Snippet", text: $name)
                        .autocorrectionDisabled()
                }
                Section("Category") {
                    Picker("Category", selection: $category) {
                        ForEach(SnippetCategory.allCases) { cat in
                            Label(cat.rawValue, systemImage: cat.icon).tag(cat)
                        }
                    }
                    .pickerStyle(.inline)
                }
            }
            .navigationTitle("Save Snippet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { onSave(name.isEmpty ? "Untitled" : name, category) }
                }
            }
        }
    }
}
