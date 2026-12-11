import Foundation
import WatchKit

struct WatchDeviceInfo {
    let bundleID: String
    let hardwareIdentifier: String   // e.g., "Watch7,5"
    let modelCategory: String        // e.g., "Apple Watch"
    let osVersion: String            // e.g., "11.2.0"
    let screenBounds: CGRect         // Useful for distinguishing case sizes
    let screenScale: CGFloat

    static var current: WatchDeviceInfo {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let osVersion = "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
        let device = WKInterfaceDevice.current()

        return WatchDeviceInfo(
            bundleID: Bundle.main.bundleIdentifier ?? "unknown",
            hardwareIdentifier: Self.hardwareIdentifier,
            modelCategory: device.model,
            osVersion: osVersion,
            screenBounds: device.screenBounds,
            screenScale: device.screenScale
        )
    }

    private static var hardwareIdentifier: String {
        #if targetEnvironment(simulator)
        if let simModel = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"],
           !simModel.isEmpty {
            return simModel
        }
        #endif

        var size: Int = 0
        guard sysctlbyname("hw.machine", nil, &size, nil, 0) == 0, size > 0 else {
            return "unknown"
        }

        var machine = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.machine", &machine, &size, nil, 0) == 0 else {
            return "unknown"
        }

        return String(cString: machine).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
