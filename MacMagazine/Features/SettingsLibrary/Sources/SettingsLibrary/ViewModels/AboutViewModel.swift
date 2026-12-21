import MessageUI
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

    @MainActor
    func send(_ report: ProblemReport) async {
        let device = await Self.currentDevice()
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        let log = ProblemDiagnostics.logExcerpt(
            from: documents.map { ProblemDiagnostics.readLogTail(in: $0) } ?? ""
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
        composeVC.setMessageBody(report.body, isHTML: false)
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
            systemVersion: UIDevice.current.systemVersion,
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
        var system = utsname()
        uname(&system)
        return withUnsafePointer(to: &system.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: Int(_SYS_NAMELEN)) { String(cString: $0) }
        }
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
