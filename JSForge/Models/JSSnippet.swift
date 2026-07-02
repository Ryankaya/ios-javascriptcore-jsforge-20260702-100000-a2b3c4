import Foundation

enum SnippetCategory: String, Codable, CaseIterable, Identifiable {
    case basics = "Basics"
    case algorithms = "Algorithms"
    case bridge = "Swift Bridge"
    case async = "Async"
    case functional = "Functional"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .basics: return "square.and.pencil"
        case .algorithms: return "flowchart"
        case .bridge: return "arrow.left.arrow.right"
        case .async: return "timer"
        case .functional: return "function"
        }
    }
}

struct JSSnippet: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var code: String
    var category: SnippetCategory
    var createdAt: Date
    var isFavorite: Bool

    init(name: String, code: String, category: SnippetCategory, isFavorite: Bool = false) {
        self.id = UUID()
        self.name = name
        self.code = code
        self.category = category
        self.createdAt = Date()
        self.isFavorite = isFavorite
    }
}

extension JSSnippet {
    static let builtIn: [JSSnippet] = [
        JSSnippet(
            name: "Hello World",
            code: """
console.log("Hello from JSForge!");
console.info("JavaScriptCore is running inside Swift");
"JSForge Ready"
""",
            category: .basics,
            isFavorite: true
        ),
        JSSnippet(
            name: "Fibonacci Sequence",
            code: """
function fibonacci(n) {
    if (n <= 1) return n;
    let a = 0, b = 1;
    for (let i = 2; i <= n; i++) {
        [a, b] = [b, a + b];
    }
    return b;
}

const results = [];
for (let i = 0; i <= 15; i++) {
    results.push(`fib(${i}) = ${fibonacci(i)}`);
}
console.log(results.join('\\n'));
fibonacci(30)
""",
            category: .algorithms
        ),
        JSSnippet(
            name: "Functional Pipeline",
            code: """
const data = Array.from({length: 20}, (_, i) => i + 1);

const result = data
    .filter(n => n % 2 === 0)
    .map(n => n * n)
    .reduce((acc, n) => acc + n, 0);

console.log("Even numbers:", data.filter(n => n % 2 === 0).join(', '));
console.log("Squared:", data.filter(n => n % 2 === 0).map(n => n * n).join(', '));
console.log("Sum of squares:", result);
result
""",
            category: .functional
        ),
        JSSnippet(
            name: "Prime Sieve",
            code: """
function sieveOfEratosthenes(limit) {
    const sieve = new Array(limit + 1).fill(true);
    sieve[0] = sieve[1] = false;
    for (let i = 2; i * i <= limit; i++) {
        if (sieve[i]) {
            for (let j = i * i; j <= limit; j += i) {
                sieve[j] = false;
            }
        }
    }
    return sieve.reduce((primes, isPrime, n) => {
        if (isPrime) primes.push(n);
        return primes;
    }, []);
}

const primes = sieveOfEratosthenes(100);
console.log(`Primes up to 100 (${primes.length} found):`);
console.log(primes.join(', '));
primes.length
""",
            category: .algorithms
        ),
        JSSnippet(
            name: "Device Info via Swift Bridge",
            code: """
// Access Swift-exported DeviceInfo object
const device = DeviceInfo;
console.log("Model:", device.deviceModel);
console.log("iOS:", device.systemVersion);
console.log("Battery:", (device.batteryLevel * 100).toFixed(0) + "%");
console.log("Screen:", device.screenWidth + " x " + device.screenHeight);
console.log("UUID:", device.generateUUID());
console.log("Timestamp:", new Date(device.currentTimestamp()).toISOString());
device.deviceModel
""",
            category: .bridge
        ),
        JSSnippet(
            name: "Math Bridge Demo",
            code: """
// Access Swift MathBridge for native-speed computation
const math = MathBridge;

// Fibonacci via Swift
console.log("Swift Fibonacci(40):", math.fibonacci(40));

// Prime check
const nums = [2, 17, 18, 97, 100, 7919];
nums.forEach(n => {
    console.log(`${n} is ${math.isPrime(n) ? 'PRIME' : 'composite'}`);
});

// Prime factors
console.log("Factors of 360:", JSON.stringify(math.primeFactors(360)));
math.fibonacci(40)
""",
            category: .bridge
        ),
        JSSnippet(
            name: "Closure & Higher-Order Functions",
            code: """
function makeCounter(start = 0, step = 1) {
    let count = start;
    return {
        increment: () => { count += step; return count; },
        decrement: () => { count -= step; return count; },
        reset: () => { count = start; return count; },
        value: () => count
    };
}

const counter = makeCounter(0, 5);
const sequence = [
    counter.increment(),
    counter.increment(),
    counter.increment(),
    counter.decrement(),
    counter.value()
];
console.log("Counter sequence:", sequence.join(' → '));

// Memoization
function memoize(fn) {
    const cache = new Map();
    return function(...args) {
        const key = JSON.stringify(args);
        if (cache.has(key)) return cache.get(key);
        const result = fn.apply(this, args);
        cache.set(key, result);
        return result;
    };
}

const memoFib = memoize(function fib(n) {
    if (n <= 1) return n;
    return memoFib(n - 1) + memoFib(n - 2);
});

console.log("Memoized fib(35):", memoFib(35));
sequence
""",
            category: .functional
        ),
        JSSnippet(
            name: "Sorting Algorithms",
            code: """
function quickSort(arr) {
    if (arr.length <= 1) return arr;
    const pivot = arr[Math.floor(arr.length / 2)];
    const left = arr.filter(x => x < pivot);
    const middle = arr.filter(x => x === pivot);
    const right = arr.filter(x => x > pivot);
    return [...quickSort(left), ...middle, ...quickSort(right)];
}

function mergeSort(arr) {
    if (arr.length <= 1) return arr;
    const mid = Math.floor(arr.length / 2);
    const left = mergeSort(arr.slice(0, mid));
    const right = mergeSort(arr.slice(mid));
    return merge(left, right);
}

function merge(left, right) {
    const result = [];
    let i = 0, j = 0;
    while (i < left.length && j < right.length) {
        if (left[i] <= right[j]) result.push(left[i++]);
        else result.push(right[j++]);
    }
    return [...result, ...left.slice(i), ...right.slice(j)];
}

const arr = Array.from({length: 15}, () => Math.floor(Math.random() * 100));
console.log("Original:", arr.join(', '));
console.log("QuickSort:", quickSort([...arr]).join(', '));
console.log("MergeSort:", mergeSort([...arr]).join(', '));
arr.length
""",
            category: .algorithms
        )
    ]
}
