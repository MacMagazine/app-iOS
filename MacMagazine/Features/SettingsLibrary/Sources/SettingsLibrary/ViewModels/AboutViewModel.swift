import MacMagazineLibrary
import MessageUI
import SwiftUI
import UIComponentsLibrary
import UserNotifications

final class AboutViewModel {
    enum ButtonAction: Equatable {
        case terms
        case privacy
        case none

        var title: String {
            switch self {
            case .terms: "Termos de Uso"
            case .privacy: "Política de Privacidade"
            case .none: ""
            }
        }

        var url: String {
            switch self {
            case .terms: URLs.terms
            case .privacy: URLs.privacy
            case .none: ""
            }
        }
    }

    @MainActor static let delegate = MailDelegate()
}

extension AboutViewModel {
    static let supportAddress = "contato@macmagazine.com.br"

    /// Opens the report over whatever is on screen, for the menu bar.
    @MainActor
    static func presentReport() {
        topViewController()?.present(UIHostingController(rootView: ProblemReportFlow()), animated: true)
    }

    @MainActor
    func send(_ report: ProblemReport) async {
        let device = await Self.currentDevice()
        let log = ProblemDiagnostics.logExcerpt(
            from: LogFile.directory.map { LogFile.tail(in: $0) } ?? ""
        )
        let attachment = ProblemDiagnostics.attachment(for: report, device: device, log: log)
        let subject = ProblemReport.subject(version: device.appVersion)

        guard MFMailComposeViewController.canSendMail() else {
            shareReport(report, attachment: attachment)
            return
        }

        let composeVC = MFMailComposeViewController()
        composeVC.mailComposeDelegate = Self.delegate
        composeVC.setSubject(subject)
        composeVC.setToRecipients([Self.supportAddress])
        let isOnMac = ProcessInfo.processInfo.isiOSAppOnMac
        composeVC.setMessageBody(isOnMac ? report.htmlBody : report.body, isHTML: isOnMac)
        composeVC.addAttachmentData(Data(attachment.utf8),
                                    mimeType: "text/plain",
                                    fileName: ProblemDiagnostics.fileName)
        Self.topViewController()?.present(composeVC, animated: true)
    }

    @MainActor
    static func currentDevice() async -> ProblemDiagnostics.Device {
        let info = Bundle.main.infoDictionary
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return ProblemDiagnostics.Device(
            appVersion: info?["CFBundleShortVersionString"] as? String ?? "desconhecida",
            build: info?["CFBundleVersion"] as? String ?? "?",
            model: machineIdentifier,
            system: system,
            language: Locale.preferredLanguages.first ?? "?",
            notifications: settings.authorizationStatus.description
        )
    }
}

private extension AboutViewModel {
    static var machineIdentifier: String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return "\(simulated) (simulador)"
        }
        if ProcessInfo.processInfo.isiOSAppOnMac { return macModel }
        var system = utsname()
        uname(&system)
        return withUnsafePointer(to: &system.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: Int(_SYS_NAMELEN)) { String(cString: $0) }
        }
    }

    /// Everything else tells an iPad app that it runs on an iPad, even on a Mac.
    static var macModel: String {
        var size = 0
        guard sysctlbyname("hw.model", nil, &size, nil, 0) == 0, size > 0 else { return "Mac" }
        var model = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.model", &model, &size, nil, 0) == 0 else { return "Mac" }
        return String(bytes: model.prefix { $0 != 0 }.map(UInt8.init(bitPattern:)), encoding: .utf8) ?? "Mac"
    }

    static var system: String {
        guard ProcessInfo.processInfo.isiOSAppOnMac else {
            return "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        }
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "macOS \(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }

    @MainActor
    static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }

    @MainActor
    func shareReport(_ report: ProblemReport, attachment: String) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(ProblemDiagnostics.fileName)
        guard (try? attachment.write(to: url, atomically: true, encoding: .utf8)) != nil,
              let top = Self.topViewController() else { return }

        let intro = "Envie este relato para \(Self.supportAddress)\n\n\(report.body)"
        let controller = UIActivityViewController(activityItems: [intro, url], applicationActivities: nil)
        controller.popoverPresentationController?.sourceView = top.view
        controller.popoverPresentationController?.sourceRect = CGRect(x: top.view.bounds.midX,
                                                                      y: top.view.bounds.midY,
                                                                      width: 0,
                                                                      height: 0)
        controller.popoverPresentationController?.permittedArrowDirections = []
        top.present(controller, animated: true)
    }
}

private extension UNAuthorizationStatus {
    var description: String {
        switch self {
        case .authorized: "autorizadas"
        case .denied: "negadas"
        case .notDetermined: "não solicitadas"
        case .provisional: "provisórias"
        case .ephemeral: "temporárias"
        @unknown default: "desconhecido"
        }
    }
}

// MARK: - Mail Methods -

class MailDelegate: NSObject, @preconcurrency MFMailComposeViewControllerDelegate {
    @MainActor
    public func mailComposeController(_ controller: MFMailComposeViewController,
                                      didFinishWith result: MFMailComposeResult,
                                      error: Error?) {
        controller.dismiss(animated: true)
    }
}
