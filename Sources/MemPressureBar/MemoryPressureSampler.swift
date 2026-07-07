import AppKit
import Foundation

enum PressureLevel: Int {
    case normal = 1
    case warning = 2
    case critical = 4

    var name: String {
        switch self {
        case .normal: return "Normal"
        case .warning: return "Warning"
        case .critical: return "Critical"
        }
    }

    var color: NSColor {
        switch self {
        case .normal: return .systemGreen
        case .warning: return .systemYellow
        case .critical: return .systemRed
        }
    }
}

struct PressureSample {
    /// Memory pressure as a percentage (0-100), i.e. 100 minus kern.memorystatus_level.
    let percent: Int
    let level: PressureLevel
}

enum MemoryPressureSampler {
    static func sample() -> PressureSample {
        let availability = sysctlInt("kern.memorystatus_level") ?? 100
        let rawLevel = sysctlInt("kern.memorystatus_vm_pressure_level") ?? PressureLevel.normal.rawValue
        let percent = min(100, max(0, 100 - availability))
        let level = PressureLevel(rawValue: rawLevel) ?? .normal
        return PressureSample(percent: percent, level: level)
    }

    private static func sysctlInt(_ name: String) -> Int? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return Int(value)
    }
}
