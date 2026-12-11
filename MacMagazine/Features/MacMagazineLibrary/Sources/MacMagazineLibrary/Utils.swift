import Foundation
import SwiftUI

public class Utils {
    static public let userAgent = "/MacMagazine"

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
