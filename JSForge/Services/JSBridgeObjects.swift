import Foundation
import JavaScriptCore
import UIKit

// MARK: - DeviceInfo Bridge

@objc protocol DeviceInfoJSExport: JSExport {
    var deviceModel: String { get }
    var systemVersion: String { get }
    var batteryLevel: Double { get }
    var screenWidth: Double { get }
    var screenHeight: Double { get }
    var isSimulator: Bool { get }
    func generateUUID() -> String
    func currentTimestamp() -> Double
}

@objc class DeviceInfoBridge: NSObject, DeviceInfoJSExport {
    var deviceModel: String {
        var sysinfo = utsname()
        uname(&sysinfo)
        return withUnsafeBytes(of: &sysinfo.machine) { ptr in
            let opt = ptr.bindMemory(to: CChar.self).baseAddress
            return opt.map { String(cString: $0) } ?? UIDevice.current.model
        }
    }

    var systemVersion: String { UIDevice.current.systemVersion }

    var batteryLevel: Double {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        UIDevice.current.isBatteryMonitoringEnabled = false
        return level < 0 ? 1.0 : Double(level)
    }

    var screenWidth: Double { Double(UIScreen.main.bounds.width) }
    var screenHeight: Double { Double(UIScreen.main.bounds.height) }

    var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    func generateUUID() -> String { UUID().uuidString }

    func currentTimestamp() -> Double { Date().timeIntervalSince1970 * 1000 }
}

// MARK: - Math Bridge

@objc protocol MathBridgeJSExport: JSExport {
    func fibonacci(_ n: Int) -> Int
    func isPrime(_ n: Int) -> Bool
    func primeFactors(_ n: Int) -> [Int]
    func gcd(_ a: Int, _ b: Int) -> Int
    func lcm(_ a: Int, _ b: Int) -> Int
    func nthPrime(_ n: Int) -> Int
}

@objc class MathBridgeImpl: NSObject, MathBridgeJSExport {
    func fibonacci(_ n: Int) -> Int {
        guard n > 1 else { return max(0, n) }
        var a = 0, b = 1
        for _ in 2...n { (a, b) = (b, a + b) }
        return b
    }

    func isPrime(_ n: Int) -> Bool {
        guard n >= 2 else { return false }
        guard n > 3 else { return true }
        guard n % 2 != 0 && n % 3 != 0 else { return false }
        var i = 5
        while i * i <= n {
            if n % i == 0 || n % (i + 2) == 0 { return false }
            i += 6
        }
        return true
    }

    func primeFactors(_ n: Int) -> [Int] {
        var n = n
        var factors: [Int] = []
        var d = 2
        while d * d <= n {
            while n % d == 0 { factors.append(d); n /= d }
            d += 1
        }
        if n > 1 { factors.append(n) }
        return factors
    }

    func gcd(_ a: Int, _ b: Int) -> Int {
        var (a, b) = (abs(a), abs(b))
        while b != 0 { (a, b) = (b, a % b) }
        return a
    }

    func lcm(_ a: Int, _ b: Int) -> Int {
        let g = gcd(a, b)
        return g == 0 ? 0 : abs(a / g * b)
    }

    func nthPrime(_ n: Int) -> Int {
        guard n >= 1 else { return 2 }
        var count = 0
        var num = 1
        while count < n { num += 1; if isPrime(num) { count += 1 } }
        return num
    }
}

// MARK: - Storage Bridge

@objc protocol StorageBridgeJSExport: JSExport {
    func setItem(_ key: String, _ value: String)
    func getItem(_ key: String) -> String?
    func removeItem(_ key: String)
    func clear()
    func keys() -> [String]
}

@objc class StorageBridgeImpl: NSObject, StorageBridgeJSExport {
    private let prefix = "jsforge.storage."

    func setItem(_ key: String, _ value: String) {
        UserDefaults.standard.set(value, forKey: prefix + key)
    }

    func getItem(_ key: String) -> String? {
        UserDefaults.standard.string(forKey: prefix + key)
    }

    func removeItem(_ key: String) {
        UserDefaults.standard.removeObject(forKey: prefix + key)
    }

    func clear() {
        let userDefaults = UserDefaults.standard
        userDefaults.dictionaryRepresentation().keys
            .filter { $0.hasPrefix(prefix) }
            .forEach { userDefaults.removeObject(forKey: $0) }
    }

    func keys() -> [String] {
        UserDefaults.standard.dictionaryRepresentation().keys
            .filter { $0.hasPrefix(prefix) }
            .map { String($0.dropFirst(prefix.count)) }
    }
}
