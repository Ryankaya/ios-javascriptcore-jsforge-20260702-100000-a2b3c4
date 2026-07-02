import Foundation
import JavaScriptCore

struct JSExecutionResult {
    let messages: [ConsoleMessage]
    let returnValue: String?
    let error: String?
    let executionTimeMs: Double
}

final class JSEngineService: @unchecked Sendable {
    private let virtualMachine: JSVirtualMachine
    private var context: JSContext

    private let deviceInfo = DeviceInfoBridge()
    private let mathBridge = MathBridgeImpl()
    private let storageBridge = StorageBridgeImpl()

    init() {
        virtualMachine = JSVirtualMachine()
        context = JSContext(virtualMachine: virtualMachine)!
        setupContext()
    }

    // MARK: - Execute

    func execute(code: String) -> JSExecutionResult {
        var messages: [ConsoleMessage] = []
        let startTime = ContinuousClock.now

        setupConsoleCapture(into: &messages)

        var jsError: String?
        context.exceptionHandler = { _, exception in
            if let msg = exception?.toString() {
                jsError = msg
                messages.append(ConsoleMessage(level: .error, text: msg))
            }
        }

        let result = context.evaluateScript(code)
        let elapsed = ContinuousClock.now - startTime
        let ms = Double(elapsed.components.seconds) * 1000 + Double(elapsed.components.attoseconds) / 1e15

        var returnStr: String? = nil
        if let val = result, !val.isUndefined, !val.isNull {
            returnStr = jsValueToDisplayString(val)
        }

        context.exceptionHandler = nil

        return JSExecutionResult(
            messages: messages,
            returnValue: returnStr,
            error: jsError,
            executionTimeMs: ms
        )
    }

    func benchmark(code: String, iterations: Int) -> BenchmarkResult {
        var times: [Double] = []

        for _ in 0..<iterations {
            let start = ContinuousClock.now
            context.evaluateScript(code)
            let elapsed = ContinuousClock.now - start
            let ms = Double(elapsed.components.seconds) * 1000 + Double(elapsed.components.attoseconds) / 1e15
            times.append(ms)
        }

        let total = times.reduce(0, +)
        let avg = total / Double(iterations)
        let min = times.min() ?? 0
        let max = times.max() ?? 0
        let opsPerSec = avg > 0 ? 1000.0 / avg : 0

        return BenchmarkResult(
            iterations: iterations,
            totalMs: total,
            minMs: min,
            maxMs: max,
            avgMs: avg,
            opsPerSecond: opsPerSec
        )
    }

    func resetContext() {
        context = JSContext(virtualMachine: virtualMachine)!
        setupContext()
    }

    // MARK: - Setup

    private func setupContext() {
        installBridgeObjects()
        installConsoleStubs()
        installGlobalUtils()
    }

    private func installBridgeObjects() {
        context.setObject(deviceInfo, forKeyedSubscript: "DeviceInfo" as NSString)
        context.setObject(mathBridge, forKeyedSubscript: "MathBridge" as NSString)
        context.setObject(storageBridge, forKeyedSubscript: "Storage" as NSString)
    }

    private func installConsoleStubs() {
        // Minimal stubs — real capture is per-execution
        let noop: @convention(block) (JSValue) -> Void = { _ in }
        let consoleObj = JSValue(newObjectIn: context)
        consoleObj?.setValue(noop, forProperty: "log")
        consoleObj?.setValue(noop, forProperty: "warn")
        consoleObj?.setValue(noop, forProperty: "error")
        consoleObj?.setValue(noop, forProperty: "info")
        context.setObject(consoleObj, forKeyedSubscript: "console" as NSString)
    }

    private func installGlobalUtils() {
        // performance.now() polyfill
        let perfObj = JSValue(newObjectIn: context)
        let nowBlock: @convention(block) () -> Double = {
            Date().timeIntervalSince1970 * 1000
        }
        perfObj?.setValue(nowBlock, forProperty: "now")
        context.setObject(perfObj, forKeyedSubscript: "performance" as NSString)

        // setTimeout stub (synchronous in JSCore — just runs immediately)
        let setTimeoutBlock: @convention(block) (JSValue, Double) -> Void = { fn, _ in
            _ = fn.call(withArguments: [])
        }
        context.setObject(setTimeoutBlock, forKeyedSubscript: "setTimeout" as NSString)
    }

    private func setupConsoleCapture(into messages: inout [ConsoleMessage]) {
        let messagesRef = UnsafeMutablePointer<[ConsoleMessage]>.allocate(capacity: 1)
        messagesRef.initialize(to: messages)

        let consoleObj = JSValue(newObjectIn: context)

        func makeCapture(_ level: ConsoleLevel) -> @convention(block) () -> Void {
            return { [weak context] in
                guard let ctx = context else { return }
                let args = ctx.evaluateScript("Array.prototype.slice.call(arguments)")
                let text: String
                if let arr = args, arr.isArray {
                    let parts = (0..<Int(arr.forProperty("length").toInt32()))
                        .compactMap { arr.objectAtIndexedSubscript($0) }
                        .map { jsValueToDisplayString($0) }
                    text = parts.joined(separator: " ")
                } else {
                    text = ""
                }
                messagesRef.pointee.append(ConsoleMessage(level: level, text: text))
            }
        }

        // Use explicit block capture for argument access
        let logBlock: @convention(block) (JSValue, JSValue, JSValue, JSValue, JSValue) -> Void = { a, b, c, d, e in
            let parts = [a, b, c, d, e].filter { !$0.isUndefined }.map { jsValueToDisplayString($0) }
            messagesRef.pointee.append(ConsoleMessage(level: .log, text: parts.joined(separator: " ")))
        }
        let warnBlock: @convention(block) (JSValue, JSValue, JSValue, JSValue, JSValue) -> Void = { a, b, c, d, e in
            let parts = [a, b, c, d, e].filter { !$0.isUndefined }.map { jsValueToDisplayString($0) }
            messagesRef.pointee.append(ConsoleMessage(level: .warn, text: parts.joined(separator: " ")))
        }
        let errorBlock: @convention(block) (JSValue, JSValue, JSValue, JSValue, JSValue) -> Void = { a, b, c, d, e in
            let parts = [a, b, c, d, e].filter { !$0.isUndefined }.map { jsValueToDisplayString($0) }
            messagesRef.pointee.append(ConsoleMessage(level: .error, text: parts.joined(separator: " ")))
        }
        let infoBlock: @convention(block) (JSValue, JSValue, JSValue, JSValue, JSValue) -> Void = { a, b, c, d, e in
            let parts = [a, b, c, d, e].filter { !$0.isUndefined }.map { jsValueToDisplayString($0) }
            messagesRef.pointee.append(ConsoleMessage(level: .info, text: parts.joined(separator: " ")))
        }

        consoleObj?.setValue(logBlock, forProperty: "log")
        consoleObj?.setValue(warnBlock, forProperty: "warn")
        consoleObj?.setValue(errorBlock, forProperty: "error")
        consoleObj?.setValue(infoBlock, forProperty: "info")
        context.setObject(consoleObj, forKeyedSubscript: "console" as NSString)

        // After evaluation the caller reads `messages` back from the pointer
        // We use a deferred approach — see flush below
        currentMessagesPtr = messagesRef
    }

    private var currentMessagesPtr: UnsafeMutablePointer<[ConsoleMessage]>?

    // Called after evaluateScript to flush captured messages
    func flushMessages() -> [ConsoleMessage] {
        guard let ptr = currentMessagesPtr else { return [] }
        let msgs = ptr.pointee
        ptr.deinitialize(count: 1)
        ptr.deallocate()
        currentMessagesPtr = nil
        return msgs
    }
}

// MARK: - JSValue Display Helper

func jsValueToDisplayString(_ value: JSValue) -> String {
    if value.isNull { return "null" }
    if value.isUndefined { return "undefined" }
    if value.isBoolean { return value.toBool() ? "true" : "false" }
    if value.isNumber { return formatNumber(value.toDouble()) }
    if value.isString { return value.toString() ?? "\"\"" }
    if value.isArray {
        let len = Int(value.forProperty("length").toInt32())
        let items = (0..<min(len, 50))
            .map { jsValueToDisplayString(value.objectAtIndexedSubscript($0)!) }
            .joined(separator: ", ")
        let suffix = len > 50 ? ", ... (\(len - 50) more)" : ""
        return "[\(items)\(suffix)]"
    }
    if value.isObject {
        if let str = value.toString(), str != "[object Object]" { return str }
        return value.toDictionary().map { dict in
            let pairs = dict.prefix(10).map { "\"\($0.key)\": \($0.value)" }.joined(separator: ", ")
            return "{\(pairs)}"
        } ?? "{}"
    }
    return value.toString() ?? ""
}

private func formatNumber(_ n: Double) -> String {
    if n.isNaN { return "NaN" }
    if n.isInfinite { return n > 0 ? "Infinity" : "-Infinity" }
    if n == n.rounded() && abs(n) < 1e15 { return String(Int(n)) }
    return String(n)
}
