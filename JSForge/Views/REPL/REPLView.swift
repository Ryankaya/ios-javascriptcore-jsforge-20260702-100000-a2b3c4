import SwiftUI

struct REPLView: View {
    @EnvironmentObject var vm: REPLViewModel
    @FocusState private var inputFocused: Bool
    @State private var scrollProxy: ScrollViewProxy? = nil

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                headerBanner

                if vm.history.isEmpty {
                    emptyState
                } else {
                    historyScroll
                }

                Divider()
                inputBar
            }
            .navigationTitle("REPL")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Clear") {
                        vm.clearHistory()
                    }
                    .disabled(!vm.hasHistory)
                    .foregroundColor(.orange)
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private var headerBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "terminal.fill")
                .foregroundColor(.accentColor)
            Text("Read–Eval–Print Loop  •  JavaScriptCore")
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Circle()
                .fill(Color.green)
                .frame(width: 7, height: 7)
            Text("Ready")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(.tertiarySystemGroupedBackground))
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "chevron.right.2")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.3))
            Text("Type JavaScript and press Run")
                .font(.headline)
                .foregroundColor(.secondary)
            VStack(alignment: .leading, spacing: 8) {
                Group {
                    REPLHintRow(code: "1 + 2", hint: "Arithmetic")
                    REPLHintRow(code: "DeviceInfo.deviceModel", hint: "Device bridge")
                    REPLHintRow(code: "MathBridge.fibonacci(20)", hint: "Native math")
                    REPLHintRow(code: "[1,2,3].map(x => x*x)", hint: "Arrays")
                }
            }
            .padding(.horizontal, 32)
            Spacer()
        }
    }

    private var historyScroll: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(vm.history) { entry in
                        REPLEntryView(entry: entry)
                            .id(entry.id)
                    }
                    if vm.isBusy {
                        HStack {
                            ProgressView().scaleEffect(0.7)
                            Text("Evaluating…")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .id("loading")
                    }
                }
            }
            .onAppear { scrollProxy = proxy }
            .onChange(of: vm.history.count) { _ in
                if let last = vm.history.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
            .onChange(of: vm.isBusy) { busy in
                if busy { proxy.scrollTo("loading", anchor: .bottom) }
            }
        }
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Text(">")
                    .font(.system(.body, design: .monospaced).bold())
                    .foregroundColor(.accentColor)

                TextField("JavaScript expression…", text: $vm.currentInput, axis: .vertical)
                    .font(.system(.body, design: .monospaced))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .lineLimit(1...5)
                    .focused($inputFocused)
                    .onSubmit {
                        if !vm.currentInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            vm.execute()
                        }
                    }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            Button {
                vm.execute()
            } label: {
                Image(systemName: vm.isBusy ? "ellipsis" : "return")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(Color.accentColor)
                    .clipShape(Circle())
            }
            .disabled(vm.isBusy || vm.currentInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(.systemGroupedBackground))
    }
}

struct REPLEntryView: View {
    let entry: REPLEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Input line
            HStack(alignment: .top, spacing: 6) {
                Text(">")
                    .font(.system(.callout, design: .monospaced).bold())
                    .foregroundColor(.accentColor)
                Text(entry.input)
                    .font(.system(.callout, design: .monospaced))
                    .textSelection(.enabled)
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 4)

            // Console messages
            if !entry.messages.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(entry.messages) { msg in
                        ConsoleLineView(message: msg)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 4)
            }

            // Return value or error
            if let error = entry.error {
                HStack(spacing: 6) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.red)
                        .font(.caption)
                    Text(error)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(.red)
                        .textSelection(.enabled)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
            }

            // Execution time
            HStack {
                Spacer()
                Text(String(format: "%.2fms", entry.executionTimeMs))
                    .font(.caption2)
                    .foregroundColor(.secondary.opacity(0.6))
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 8)

            Divider().padding(.leading, 14)
        }
    }
}

struct REPLHintRow: View {
    let code: String
    let hint: String

    var body: some View {
        HStack(spacing: 8) {
            Text(">")
                .font(.system(.subheadline, design: .monospaced))
                .foregroundColor(.accentColor)
            Text(code)
                .font(.system(.subheadline, design: .monospaced))
            Spacer()
            Text(hint)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
