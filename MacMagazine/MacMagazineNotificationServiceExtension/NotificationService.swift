import MacMagazineLibrary
import os
import UserNotifications
import WidgetKit

final class NotificationService: UNNotificationServiceExtension {

    private var contentHandler: ((UNNotificationContent) -> Void)?
    private var bestAttemptContent: UNMutableNotificationContent?
    private var downloadTask: URLSessionDataTask?

    private let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.brit.macmagazine",
        category: "NotificationService"
    )

    override func didReceive(
        _ request: UNNotificationRequest,
        withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
    ) {
        self.contentHandler = contentHandler
        let mutableContent = (request.content.mutableCopy() as? UNMutableNotificationContent) ?? UNMutableNotificationContent()
        mutableContent.badge = PushNotificationStore.incrementBadgeCount()
        self.bestAttemptContent = mutableContent

        WidgetCenter.shared.reloadAllTimelines()

        if let bestAttemptContent {
            guard let imagePath = extractImageURLString(from: request.content.userInfo),
                  let url = URL(string: imagePath) else {
                logger.error("Missing or invalid image URL in userInfo")
                contentHandler(mutableContent)
                return
            }

            logger.info("Downloading image from: \(url.absoluteString, privacy: .public)")

            downloadAttachment(from: url) { attachment in
                if let attachment {
                    bestAttemptContent.attachments = [attachment]
                }
                contentHandler(bestAttemptContent)
            }
        }
    }

    override func serviceExtensionTimeWillExpire() {
        logger.warning("serviceExtensionTimeWillExpire called")
        downloadTask?.cancel()
        if let contentHandler, let bestAttemptContent {
            contentHandler(bestAttemptContent)
        }
    }
}

private extension NotificationService {
    func extractImageURLString(from userInfo: [AnyHashable: Any]) -> String? {
        guard let custom = userInfo["custom"] as? [String: Any],
              let additionalData = custom["a"] as? [String: Any],
              let imagePath = additionalData["image"] as? String,
              !imagePath.isEmpty else {
            return nil
        }
        return imagePath
    }

    func resolveExtension(url: URL, response: HTTPURLResponse) -> String {
        switch response.mimeType?.lowercased() {
        case "image/png":
            return "png"
        case "image/gif":
            return "gif"
        case "image/jpeg", "image/jpg":
            return "jpg"
        default:
            let pathExt = url.pathExtension.lowercased()
            return pathExt.isEmpty ? "jpg" : pathExt
        }
    }

    func downloadAttachment(from url: URL,
                            completion: @escaping (UNNotificationAttachment?) -> Void) {
        let task = URLSession.shared.downloadTask(with: url) { tempURL, response, error in
            guard let tempURL,
                  error == nil,
                  let httpResponse = response as? HTTPURLResponse else {
                completion(nil)
                return
            }

            // The file needs a real extension or iOS can't tell what type it is.
            let fileExtension = self.resolveExtension(url: url, response: httpResponse)
            let destination = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension(fileExtension)

            do {
                try FileManager.default.moveItem(at: tempURL, to: destination)
                let attachment = try UNNotificationAttachment(identifier: "image",
                                                              url: destination,
                                                              options: nil)
                self.logger.info("attachment: \(destination, privacy: .public)")

                completion(attachment)
            } catch {
                completion(nil)
            }
        }
        task.resume()
    }
}
