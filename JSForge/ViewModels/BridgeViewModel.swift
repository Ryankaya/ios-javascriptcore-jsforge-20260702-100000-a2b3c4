import Foundation

struct BridgeExample: Identifiable {
    let id: UUID
    let title: String
    let subtitle: String
    let description: String
    let code: String
    let category: BridgeCategory
}

enum BridgeCategory: String, CaseIterable, Identifiable {
    case device = "Device"
    case math = "Math"
    case storage = "Storage"
    case interop = "Interop"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .device: return "iphone"
        case .math: return "function"
        case .storage: return "externaldrive"
        case .interop: return "arrow.left.arrow.right"
        }
    }
    var color: String {
        switch self {
        case .device: return "blue"
        case .math: return "purple"
        case .storage: return "orange"
        case .interop: return "green"
        }
    }
}

extension BridgeExample {
    static let all: [BridgeExample] = [
        BridgeExample(
            id: UUID(),
            title: "Device Fingerprint",
            subtitle: "DeviceInfo bridge",
            description: "Read device model, OS version, battery and screen from JavaScript using a Swift-exported class.",
            code: """
const d = DeviceInfo;
const info = {
    model: d.deviceModel,
    ios: d.systemVersion,
    battery: (d.batteryLevel * 100).toFixed(1) + '%',
    screen: d.screenWidth + 'x' + d.screenHeight,
    simulator: d.isSimulator,
    uuid: d.generateUUID()
};
Object.entries(info).forEach(([k, v]) => console.log(k + ':', v));
JSON.stringify(info, null, 2)
""",
            category: .device
        ),
        BridgeExample(
            id: UUID(),
            title: "Native Fibonacci",
            subtitle: "MathBridge — Swift speed in JS",
            description: "Call Swift's iterative Fibonacci from JavaScript. MathBridgeImpl runs at native speed without JIT constraints.",
            code: """
// Swift-native fibonacci — much faster than JS recursive version
const results = [];
for (let n = 0; n <= 50; n += 5) {
    const start = performance.now();
    const val = MathBridge.fibonacci(n);
    const ms = (performance.now() - start).toFixed(4);
    results.push(`fib(${n}) = ${val}  [${ms}ms]`);
}
console.log(results.join('\\n'));
MathBridge.fibonacci(78)
""",
            category: .math
        ),
        BridgeExample(
            id: UUID(),
            title: "Prime Analysis",
            subtitle: "MathBridge — isPrime + primeFactors",
            description: "Use Swift's native prime sieve and factorization from JavaScript. Great for heavy mathematical work that benefits from compiled speed.",
            code: """
// Find twin primes up to 200
const twins = [];
for (let n = 2; n <= 200; n++) {
    if (MathBridge.isPrime(n) && MathBridge.isPrime(n + 2)) {
        twins.push([n, n + 2]);
    }
}
console.log('Twin primes up to 200:');
twins.forEach(([a, b]) => console.log(`  (${a}, ${b})`));

// Factorize a few interesting numbers
[360, 1024, 999, 2310, 9699690].forEach(n => {
    const f = MathBridge.primeFactors(n);
    console.log(`${n} = ${f.join(' × ')}`);
});
twins.length
""",
            category: .math
        ),
        BridgeExample(
            id: UUID(),
            title: "JS localStorage Polyfill",
            subtitle: "StorageBridge — persist from JS",
            description: "JavaScript code that reads and writes to iOS UserDefaults via the Swift StorageBridge, persisting data across REPL sessions.",
            code: """
// Write some values
Storage.setItem('user', 'JSForge Explorer');
Storage.setItem('score', '9001');
Storage.setItem('theme', 'dark');

console.log('Stored keys:', JSON.stringify(Storage.keys()));

// Read them back
console.log('user:', Storage.getItem('user'));
console.log('score:', parseInt(Storage.getItem('score'), 10) + 1);

// Delete one
Storage.removeItem('score');
console.log('After delete:', JSON.stringify(Storage.keys()));

Storage.getItem('user')
""",
            category: .storage
        ),
        BridgeExample(
            id: UUID(),
            title: "Swift Error Propagation",
            subtitle: "JSExport exception handling",
            description: "See how Swift exceptions thrown during bridge calls surface as JavaScript errors you can catch with try/catch.",
            code: """
// Normal call
console.log("GCD(48, 18):", MathBridge.gcd(48, 18));
console.log("LCM(12, 18):", MathBridge.lcm(12, 18));
console.log("100th prime:", MathBridge.nthPrime(100));

// Generate a UUID on each call
const uuids = Array.from({length: 3}, () => DeviceInfo.generateUUID());
console.log("Generated UUIDs:");
uuids.forEach(u => console.log("  " + u));

// Use performance.now() polyfill
const t0 = performance.now();
let sum = 0;
for (let i = 0; i < 1000000; i++) sum += i;
console.log(`Sum: ${sum}  [${(performance.now() - t0).toFixed(2)}ms]`);
sum
""",
            category: .interop
        ),
        BridgeExample(
            id: UUID(),
            title: "Multi-Bridge Composition",
            subtitle: "Combine DeviceInfo + Math + Storage",
            description: "Real-world scenario: read device data, compute analytics with Swift's math, and persist the result to storage.",
            code: """
// Simulate an analytics snapshot
const snapshot = {
    device: DeviceInfo.deviceModel,
    timestamp: new Date(DeviceInfo.currentTimestamp()).toISOString(),
    screenArea: Math.round(DeviceInfo.screenWidth * DeviceInfo.screenHeight),
    primeScreenArea: MathBridge.isPrime(Math.round(DeviceInfo.screenWidth * DeviceInfo.screenHeight)),
    sessionId: DeviceInfo.generateUUID().slice(0, 8)
};

// Persist snapshot
Storage.setItem('last_snapshot', JSON.stringify(snapshot));

// Read it back and display
const saved = JSON.parse(Storage.getItem('last_snapshot'));
console.log('Analytics Snapshot:');
Object.entries(saved).forEach(([k, v]) => console.log(`  ${k}: ${v}`));

// Compute a running session count
const count = parseInt(Storage.getItem('session_count') || '0', 10) + 1;
Storage.setItem('session_count', String(count));
console.log('Session count:', count);

snapshot.sessionId
""",
            category: .interop
        )
    ]
}

@MainActor
final class BridgeViewModel: ObservableObject {
    @Published var examples: [BridgeExample] = BridgeExample.all
    @Published var selectedExample: BridgeExample? = BridgeExample.all.first
    @Published var output: [ConsoleMessage] = []
    @Published var returnValue: String? = nil
    @Published var executionTimeMs: Double = 0
    @Published var isRunning = false
    @Published var selectedCategory: BridgeCategory? = nil

    private let engine = JSEngineService()

    var filteredExamples: [BridgeExample] {
        if let cat = selectedCategory { return examples.filter { $0.category == cat } }
        return examples
    }

    func runExample(_ example: BridgeExample) {
        guard !isRunning else { return }
        isRunning = true
        selectedExample = example
        output = []
        returnValue = nil

        let code = example.code
        let engine = self.engine
        Task.detached(priority: .userInitiated) { [weak self] in
            let result = engine.execute(code: code)
            let captured = engine.flushMessages()
            await MainActor.run {
                self?.output = result.messages + captured
                self?.returnValue = result.returnValue
                self?.executionTimeMs = result.executionTimeMs
                if let ret = result.returnValue {
                    self?.output.append(ConsoleMessage(level: .result, text: "← \(ret)"))
                }
                self?.isRunning = false
            }
        }
    }
}
