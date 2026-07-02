import Foundation

struct BenchmarkResult {
    let iterations: Int
    let totalMs: Double
    let minMs: Double
    let maxMs: Double
    let avgMs: Double
    let opsPerSecond: Double
}

struct JSBenchmark: Identifiable {
    let id: UUID
    let name: String
    let description: String
    let code: String
    let iterations: Int
    var result: BenchmarkResult?

    init(name: String, description: String, code: String, iterations: Int = 100) {
        self.id = UUID()
        self.name = name
        self.description = description
        self.code = code
        self.iterations = iterations
        self.result = nil
    }
}

extension JSBenchmark {
    static let defaults: [JSBenchmark] = [
        JSBenchmark(
            name: "Fibonacci(35)",
            description: "Recursive Fibonacci — tests function call overhead",
            code: """
(function fib(n) {
    if (n <= 1) return n;
    return fib(n-1) + fib(n-2);
})(35)
""",
            iterations: 5
        ),
        JSBenchmark(
            name: "Bubble Sort 1000",
            description: "Sort 1000 random integers — tests array/loop performance",
            code: """
(function() {
    const arr = Array.from({length: 1000}, () => Math.random() * 10000 | 0);
    for (let i = 0; i < arr.length; i++)
        for (let j = 0; j < arr.length - i - 1; j++)
            if (arr[j] > arr[j+1]) { const t = arr[j]; arr[j] = arr[j+1]; arr[j+1] = t; }
    return arr[arr.length - 1];
})()
""",
            iterations: 20
        ),
        JSBenchmark(
            name: "String Concatenation",
            description: "Build a 10K-character string — tests GC pressure",
            code: """
(function() {
    let s = '';
    for (let i = 0; i < 1000; i++) s += 'JSForge' + i;
    return s.length;
})()
""",
            iterations: 100
        ),
        JSBenchmark(
            name: "JSON Parse/Stringify",
            description: "Roundtrip 500-item object — tests serialization",
            code: """
(function() {
    const obj = {items: Array.from({length: 500}, (_, i) => ({id: i, name: 'item' + i, value: Math.random()}))};
    const json = JSON.stringify(obj);
    const parsed = JSON.parse(json);
    return parsed.items.length;
})()
""",
            iterations: 50
        ),
        JSBenchmark(
            name: "Array Reduce Chain",
            description: "Chained map/filter/reduce on 10K elements",
            code: """
(function() {
    return Array.from({length: 10000}, (_, i) => i)
        .filter(n => n % 2 === 0)
        .map(n => n * n)
        .reduce((a, b) => a + b, 0);
})()
""",
            iterations: 30
        ),
        JSBenchmark(
            name: "Regex Matching",
            description: "Pattern match 2000 strings — tests regex engine",
            code: """
(function() {
    const pattern = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$/;
    const emails = Array.from({length: 2000}, (_, i) =>
        i % 3 === 0 ? `user${i}@example.com` : `invalid-email-${i}`
    );
    return emails.filter(e => pattern.test(e)).length;
})()
""",
            iterations: 30
        )
    ]
}
