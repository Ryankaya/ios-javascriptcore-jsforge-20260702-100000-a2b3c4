import SwiftUI

struct BridgeView: View {
    @EnvironmentObject var vm: BridgeViewModel

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                bridgeCategoryFilter
                exampleList
            }
            .navigationTitle("Swift ↔ JS Bridge")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }

    private var bridgeCategoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(
                    label: "All",
                    icon: "square.grid.2x2",
                    isSelected: vm.selectedCategory == nil,
                    action: { vm.selectedCategory = nil }
                )
                ForEach(BridgeCategory.allCases) { cat in
                    FilterChip(
                        label: cat.rawValue,
                        icon: cat.icon,
                        isSelected: vm.selectedCategory == cat,
                        action: {
                            vm.selectedCategory = vm.selectedCategory == cat ? nil : cat
                        }
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(Color(.systemGroupedBackground))
    }

    private var exampleList: some View {
        List(vm.filteredExamples) { example in
            NavigationLink(destination: BridgeDetailView(example: example).environmentObject(vm)) {
                BridgeExampleRow(example: example)
            }
        }
        .listStyle(.insetGrouped)
    }
}

struct BridgeExampleRow: View {
    let example: BridgeExample

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(categoryColor(example.category).opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: example.category.icon)
                    .foregroundColor(categoryColor(example.category))
                    .font(.headline)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(example.title)
                    .font(.subheadline.bold())
                Text(example.subtitle)
                    .font(.caption)
                    .foregroundColor(.accentColor)
                Text(example.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
    }

    private func categoryColor(_ cat: BridgeCategory) -> Color {
        switch cat {
        case .device: return .blue
        case .math: return .purple
        case .storage: return .orange
        case .interop: return .green
        }
    }
}

struct BridgeDetailView: View {
    let example: BridgeExample
    @EnvironmentObject var vm: BridgeViewModel

    var body: some View {
        VStack(spacing: 0) {
            codePanel
            Divider()
            ConsolePanelView(
                messages: vm.output,
                executionTimeMs: vm.executionTimeMs,
                onClear: { vm.output = []; vm.returnValue = nil }
            )
        }
        .navigationTitle(example.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    vm.runExample(example)
                } label: {
                    if vm.isRunning {
                        ProgressView().scaleEffect(0.8)
                    } else {
                        Label("Run", systemImage: "play.fill")
                    }
                }
                .disabled(vm.isRunning)
                .foregroundColor(.green)
            }
        }
        .onAppear {
            vm.output = []
            vm.returnValue = nil
        }
    }

    private var codePanel: some View {
        VStack(spacing: 0) {
            HStack {
                Label("JavaScript Code", systemImage: "curlybraces")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                Spacer()
                Text(example.category.rawValue)
                    .font(.caption2.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(categoryColor(example.category))
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.tertiarySystemGroupedBackground))

            ScrollView {
                Text(example.code)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .frame(maxHeight: 220)
            .background(Color(.secondarySystemGroupedBackground))

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Description")
                        .font(.caption2.bold())
                        .foregroundColor(.secondary)
                    Text(example.description)
                        .font(.caption)
                        .foregroundColor(.primary)
                }
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGroupedBackground))
        }
    }

    private func categoryColor(_ cat: BridgeCategory) -> Color {
        switch cat {
        case .device: return .blue
        case .math: return .purple
        case .storage: return .orange
        case .interop: return .green
        }
    }
}
