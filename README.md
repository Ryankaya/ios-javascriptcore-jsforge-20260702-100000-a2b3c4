# JSForge — JavaScriptCore iOS Demo

A production-level SwiftUI iOS app showcasing **JavaScriptCore** (JSC) — Apple's embedded JavaScript engine — to run, bridge, benchmark, and interactively evaluate JavaScript directly on-device without a web view.

## Feature Highlights

### JavaScriptCore APIs Demonstrated

| API | Usage |
|-----|-------|
| `JSVirtualMachine` | Owns the JS heap; shared across all `JSContext` instances |
| `JSContext` | Execution environment for JavaScript; hosts globals & bridged objects |
| `JSValue` | Swift ↔ JS type bridge: number, string, bool, array, object, null, undefined |
| `JSExport` protocol | Mark Swift `@objc` protocols so entire classes are visible from JavaScript |
| `context.evaluateScript(_:)` | Synchronous JS evaluation with return value |
| `context.exceptionHandler` | Catch JS exceptions as `JSValue` strings |
| `context.setObject(_:forKeyedSubscript:)` | Inject Swift objects / functions as JS globals |
| `JSValue.call(withArguments:)` | Call a JS function from Swift |
| `@convention(block)` closures | Export Swift closures as JS functions |

### App Structure (4-tab MVVM)

**Playground** — Code editor with an 8-snippet library (algorithms, functional, bridge examples). Resizable editor pane, run button, console output with color-coded levels (`log` / `warn` / `error` / `info` / `result`), execution timer, save-snippet sheet, context-reset.

**Swift↔JS Bridge** — Six interactive examples demonstrating the `JSExport` protocol:
- `DeviceInfoBridge` — exposes device model, iOS version, battery level, screen size, UUID generation to JS
- `MathBridgeImpl` — native Swift Fibonacci, primality test, factorization, GCD/LCM callable from JS
- `StorageBridgeImpl` — `localStorage`-style API backed by `UserDefaults`; data persists across sessions

**Benchmarks** — Six JS workloads (Fibonacci, sort, string ops, JSON, reduce chain, regex) run N iterations each. Reports min / max / avg ms and ops/sec. "Run All" sequential mode with progress indicator.

**REPL** — Read-Eval-Print Loop. Multi-line input, history scroll, color-coded output, return-value display, execution timing per entry, history clear with context reset.

## Architecture

```
JSForge/
├── App/              # @main entry
├── Models/           # JSSnippet, BenchmarkModels, ConsoleMessage (value types, Codable)
├── Services/
│   ├── JSEngineService.swift      # JSVirtualMachine + JSContext lifecycle, console capture
│   └── JSBridgeObjects.swift      # JSExport classes: DeviceInfoBridge, MathBridgeImpl, StorageBridgeImpl
├── ViewModels/       # @MainActor ObservableObject VMs (Playground, Bridge, Benchmark, REPL)
└── Views/            # SwiftUI only; no business logic
```

- **Models**: value types (structs/enums), `Codable`
- **ViewModels**: `@MainActor ObservableObject`, `@Published`, `Task.detached` for off-main JS evaluation
- **Views**: pure SwiftUI rendering, zero business logic

## Apple Documentation References

1. **JavaScriptCore Framework Overview**  
   https://developer.apple.com/documentation/javascriptcore

2. **JSContext — Execution environment for JavaScript**  
   https://developer.apple.com/documentation/javascriptcore/jscontext

3. **JSValue — A JavaScript value**  
   https://developer.apple.com/documentation/javascriptcore/jsvalue

4. **JSExport — Export Swift/ObjC APIs to JavaScript**  
   https://developer.apple.com/documentation/javascriptcore/jsexport

5. **JSVirtualMachine — Represents a single JavaScript VM**  
   https://developer.apple.com/documentation/javascriptcore/jsvirtualmachine

## Requirements

- iOS 16.2+
- Xcode 15+
- Swift 5.9

## Setup

```bash
xcodegen generate
open JSForge.xcodeproj
```

Select an iOS 16.2+ simulator or device and run.
