import Foundation
import SwiftUI

public class Utils {
    static public let userAgent = userAgent(onMac: ProcessInfo.processInfo.isiOSAppOnMac)

    /// The web engine of iPad apps on a Mac lacks Media Source, the only way YouTube has to play above 360p, except
    /// for HLS (up to 1080p), which it only offers to Safari on a Mac. The engine does not introduce itself as such.
    static public let safariUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 "
        + "(KHTML, like Gecko) Version/26.0 Safari/605.1.15"

    /// The site looks for the name of the app.
    static func userAgent(onMac: Bool) -> String {
        let name = "/MacMagazine"
        return onMac ? "\(safariUserAgent) \(name)" : name
    }

    static public var hardwareIdentifier: String {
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

        let nullTerminatedMachine = machine.prefix { $0 != 0 }
        return String(bytes: nullTerminatedMachine.map { UInt8(bitPattern: $0) }, encoding: .utf8) ?? "unknown"
    }

    static public var appVersion: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }

    static var appBuild: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
    }

    static var pushEnvironment: PushNotificationSubscribePayload.PushEnvironment {
        #if DEBUG
        .sandbox
        #else
        .production
        #endif
    }

    static var osVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let osVersion = "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
        return osVersion
    }
}

#if os(iOS) || os(visionOS)
import UIKit

public extension Utils {
    @MainActor
    static func isDarkMode(for colorSchema: ColorScheme?) -> Bool {
        if colorSchema == nil {
            (UIApplication.shared.connectedScenes.first as? UIWindowScene)?
                .windows.first?
                .rootViewController?
                .traitCollection.userInterfaceStyle == .dark
        } else {
            colorSchema == .dark
        }
    }
}
#else
public extension Utils {
    @MainActor
    static func isDarkMode() -> Bool {
        false
    }
}
#endif
