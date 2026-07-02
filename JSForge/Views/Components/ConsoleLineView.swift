import SwiftUI

struct ConsoleLineView: View {
    let message: ConsoleMessage

    private var icon: String {
        switch message.level {
        case .log: return "chevron.right"
        case .warn: return "exclamationmark.triangle.fill"
        case .error: return "xmark.circle.fill"
        case .info: return "info.circle.fill"
        case .result: return "arrow.turn.down.right"
        }
    }

    private var color: Color {
        switch message.level {
        case .log: return .primary
        case .warn: return .yellow
        case .error: return .red
        case .info: return .cyan
        case .result: return .green
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundColor(color)
                .frame(width: 14)
                .padding(.top, 2)

            Text(message.text)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(color)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 1)
    }
}

struct ConsolePanelView: View {
    let messages: [ConsoleMessage]
    let executionTimeMs: Double
    let onClear: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label("Console", systemImage: "terminal")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                Spacer()
                if executionTimeMs > 0 {
                    Text(String(format: "%.2fms", executionTimeMs))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.15))
                        .clipShape(Capsule())
                }
                Button(action: onClear) {
                    Image(systemName: "trash")
                        .font(.caption)
                }
                .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGroupedBackground))

            Divider()

            if messages.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "terminal")
                        .font(.largeTitle)
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("Run code to see output")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            ForEach(messages) { msg in
                                ConsoleLineView(message: msg)
                                    .padding(.horizontal, 12)
                                    .id(msg.id)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    .onChange(of: messages.count) { _ in
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }
            }
        }
        .background(Color(.systemBackground))
    }
}
