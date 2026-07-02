import Foundation

@MainActor
final class BenchmarkViewModel: ObservableObject {
    @Published var benchmarks: [JSBenchmark] = JSBenchmark.defaults
    @Published var isRunningAll = false
    @Published var runningId: UUID? = nil
    @Published var progressIndex: Int = 0

    private let engine = JSEngineService()

    func runBenchmark(_ benchmark: JSBenchmark) {
        guard runningId == nil else { return }
        let id = benchmark.id
        runningId = id

        let engine = self.engine
        Task.detached(priority: .userInitiated) { [weak self] in
            let result = engine.benchmark(code: benchmark.code, iterations: benchmark.iterations)
            await MainActor.run {
                if let idx = self?.benchmarks.firstIndex(where: { $0.id == id }) {
                    self?.benchmarks[idx].result = result
                }
                self?.runningId = nil
            }
        }
    }

    func runAll() {
        guard !isRunningAll else { return }
        isRunningAll = true
        progressIndex = 0

        let snapshot = benchmarks
        let engine = self.engine
        Task.detached(priority: .userInitiated) { [weak self] in
            for (i, benchmark) in snapshot.enumerated() {
                let result = engine.benchmark(code: benchmark.code, iterations: benchmark.iterations)
                await MainActor.run {
                    if let idx = self?.benchmarks.firstIndex(where: { $0.id == benchmark.id }) {
                        self?.benchmarks[idx].result = result
                    }
                    self?.progressIndex = i + 1
                }
            }
            await MainActor.run {
                self?.isRunningAll = false
            }
        }
    }

    func clearResults() {
        for i in benchmarks.indices {
            benchmarks[i].result = nil
        }
    }

    var completedCount: Int {
        benchmarks.filter { $0.result != nil }.count
    }

    var fastestBenchmark: JSBenchmark? {
        benchmarks.compactMap { b -> (JSBenchmark, Double)? in
            guard let r = b.result else { return nil }
            return (b, r.avgMs)
        }
        .min { $0.1 < $1.1 }
        .map(\.0)
    }

    var totalTimeMs: Double {
        benchmarks.compactMap(\.result?.totalMs).reduce(0, +)
    }
}
