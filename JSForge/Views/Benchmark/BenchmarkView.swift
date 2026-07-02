import SwiftUI

struct BenchmarkView: View {
    @EnvironmentObject var vm: BenchmarkViewModel

    var body: some View {
        NavigationView {
            List {
                if vm.completedCount > 0 {
                    summarySection
                }
                benchmarkSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Benchmarks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarLeading) {
                    if vm.completedCount > 0 {
                        Button("Clear") { vm.clearResults() }
                            .foregroundColor(.orange)
                    }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    if vm.isRunningAll {
                        VStack(spacing: 2) {
                            ProgressView(value: Double(vm.progressIndex), total: Double(vm.benchmarks.count))
                                .frame(width: 60)
                            Text("\(vm.progressIndex)/\(vm.benchmarks.count)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    } else {
                        Button {
                            vm.runAll()
                        } label: {
                            Label("Run All", systemImage: "forward.fill")
                        }
                        .foregroundColor(.green)
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private var summarySection: some View {
        Section("Summary") {
            HStack(spacing: 12) {
                MetricBadge(
                    label: "Completed",
                    value: "\(vm.completedCount)/\(vm.benchmarks.count)",
                    color: .blue
                )
                MetricBadge(
                    label: "Total Time",
                    value: formatMs(vm.totalTimeMs),
                    color: .purple
                )
                if let fastest = vm.fastestBenchmark {
                    MetricBadge(
                        label: "Fastest",
                        value: fastest.name.components(separatedBy: " ").first ?? fastest.name,
                        color: .green
                    )
                }
            }
            .listRowInsets(EdgeInsets())
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
    }

    private var benchmarkSection: some View {
        Section("JavaScript Workloads") {
            ForEach(vm.benchmarks) { benchmark in
                NavigationLink(destination: BenchmarkDetailView(benchmark: benchmark).environmentObject(vm)) {
                    BenchmarkRow(benchmark: benchmark, isRunning: vm.runningId == benchmark.id)
                }
            }
        }
    }

    private func formatMs(_ ms: Double) -> String {
        if ms >= 1000 { return String(format: "%.2fs", ms / 1000) }
        return String(format: "%.1fms", ms)
    }
}

struct BenchmarkRow: View {
    let benchmark: JSBenchmark
    let isRunning: Bool

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(isRunning ? Color.orange.opacity(0.15) : Color.accentColor.opacity(0.1))
                    .frame(width: 36, height: 36)
                if isRunning {
                    ProgressView().scaleEffect(0.6)
                } else {
                    Image(systemName: benchmark.result != nil ? "checkmark.circle.fill" : "timer")
                        .foregroundColor(benchmark.result != nil ? .green : .accentColor)
                        .font(.subheadline)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(benchmark.name)
                    .font(.subheadline.bold())
                Text(benchmark.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                if let result = benchmark.result {
                    Text(String(format: "avg %.2fms  •  %.0f ops/s", result.avgMs, result.opsPerSecond))
                        .font(.caption2)
                        .foregroundColor(.green)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct BenchmarkDetailView: View {
    let benchmark: JSBenchmark
    @EnvironmentObject var vm: BenchmarkViewModel

    private var current: JSBenchmark {
        vm.benchmarks.first { $0.id == benchmark.id } ?? benchmark
    }

    var body: some View {
        List {
            Section("Code") {
                Text(benchmark.code)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .padding(.vertical, 4)
            }

            if let result = current.result {
                Section("Results  (\(result.iterations) iterations)") {
                    HStack(spacing: 10) {
                        MetricBadge(label: "Avg", value: formatMs(result.avgMs), color: .accentColor)
                        MetricBadge(label: "Min", value: formatMs(result.minMs), color: .green)
                        MetricBadge(label: "Max", value: formatMs(result.maxMs), color: .red)
                    }
                    .listRowInsets(EdgeInsets())
                    .padding(12)

                    LabeledContent("Ops/sec") {
                        Text(String(format: "%.0f", result.opsPerSecond))
                            .font(.system(.body, design: .monospaced))
                    }
                    LabeledContent("Total time") {
                        Text(formatMs(result.totalMs))
                            .font(.system(.body, design: .monospaced))
                    }
                    LabeledContent("Iterations") {
                        Text("\(result.iterations)")
                            .font(.system(.body, design: .monospaced))
                    }
                }
            }

            Section("Description") {
                Text(benchmark.description)
                    .font(.callout)
                    .foregroundColor(.secondary)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(benchmark.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    vm.runBenchmark(benchmark)
                } label: {
                    if vm.runningId == benchmark.id {
                        ProgressView().scaleEffect(0.8)
                    } else {
                        Label("Run", systemImage: "play.fill")
                    }
                }
                .disabled(vm.runningId != nil)
                .foregroundColor(.green)
            }
        }
    }

    private func formatMs(_ ms: Double) -> String {
        if ms >= 1000 { return String(format: "%.3fs", ms / 1000) }
        if ms < 0.1 { return String(format: "%.3fms", ms) }
        return String(format: "%.2fms", ms)
    }
}
