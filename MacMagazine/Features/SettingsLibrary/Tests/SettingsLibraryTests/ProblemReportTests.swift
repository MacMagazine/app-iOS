import Foundation
@testable import MacMagazineLibrary
@testable import SettingsLibrary
import Testing

@Suite("ProblemReport Tests")
struct ProblemReportTests {

    @Test("Should require a meaningful description before submitting",
          arguments: [("", false), ("   \n ", false), ("bug", false), ("O app fecha sozinho", true)])
    func canSubmit(text: String, expected: Bool) {
        var sut = ProblemReport()
        sut.whatHappened = text
        sut.screen = .news
        sut.frequency = .once

        #expect(sut.canSubmit == expected)
    }

    @Test("Should start with nothing selected and require screen and frequency")
    func requiresChoices() {
        var sut = ProblemReport()
        sut.whatHappened = "O app fecha sozinho"

        #expect(sut.screen == nil)
        #expect(sut.frequency == nil)
        #expect(!sut.canSubmit)

        sut.screen = .videos
        #expect(!sut.canSubmit)

        sut.frequency = .always
        #expect(sut.canSubmit)
    }

    @Test("Should list screens in the agreed order, with widget and watch apart")
    func screenOrder() throws {
        let order = ProblemReport.Screen.allCases
        let post = try #require(order.firstIndex(of: .post))
        let videos = try #require(order.firstIndex(of: .videos))
        let podcasts = try #require(order.firstIndex(of: .podcasts))
        let instagram = try #require(order.firstIndex(of: .instagram))

        #expect(order.firstIndex(of: .offers) == post + 1)
        #expect(videos == post + 2)
        #expect(podcasts == videos + 1)
        #expect(instagram == podcasts + 1)
        #expect(Set(order).isSuperset(of: [.widget, .watch]))
        #expect(ProblemReport.Screen.other.title == "Outra/não sei")
    }

    @Test("Should build the subject with the app version")
    func subject() {
        #expect(ProblemReport.subject(version: "5.1.4") == "Relato de problema no app MacMagazine 5.1.4")
        #expect(ProblemReport.subject(version: nil) == "Relato de problema no app MacMagazine versão desconhecida")
    }

    @Test("Should include every answer in the body")
    func body() {
        var sut = ProblemReport()
        sut.whatHappened = "  O app fecha ao abrir um post  "
        sut.screen = .post
        sut.frequency = .always

        let body = sut.body

        #expect(body.contains("O app fecha ao abrir um post"))
        #expect(body.contains(ProblemReport.Screen.post.title))
        #expect(body.contains(ProblemReport.Frequency.always.title))
        #expect(body.contains(ProblemDiagnostics.fileName))
    }

    @Test("Should keep the lines and escape the text in the HTML body")
    func htmlBody() {
        var sut = ProblemReport()
        sut.whatHappened = "Título <b> & texto\nsegunda linha"

        #expect(sut.htmlBody.contains("Título &lt;b&gt; &amp; texto<br>segunda linha"))
        #expect(!sut.htmlBody.contains("\n"))
    }

    @Test("Should expose a unique title for each option")
    func uniqueTitles() {
        let screens = ProblemReport.Screen.allCases.map(\.title)
        let frequencies = ProblemReport.Frequency.allCases.map(\.title)

        #expect(Set(screens).count == screens.count)
        #expect(Set(frequencies).count == frequencies.count)
    }
}

@Suite("ProblemDiagnostics Tests")
struct ProblemDiagnosticsTests {

    private let device = ProblemDiagnostics.Device(appVersion: "5.1.4",
                                                   build: "120",
                                                   model: "iPhone19,7",
                                                   system: "iOS 26.2",
                                                   language: "pt-BR",
                                                   notifications: "autorizadas")

    @Test("Should drop CloudKit status lines that did not change")
    func dropsIdleStatusChanges() {
        let raw = """
        21/12/2026 14:35 💬 [Database.swift - observeCloudKitChanges(): 252] database status: from checking to checking
        21/12/2026 14:35 💬 [Database.swift - observeCloudKitChanges(): 282] database status: from checking to syncing
        """

        let result = ProblemDiagnostics.logExcerpt(from: raw)

        #expect(!result.contains("from checking to checking"))
        #expect(result.contains("from checking to syncing"))
    }

    @Test("Should find the entries written by the logger of the app")
    func keepsEntriesOfTheAppLogger() {
        let entries = ["linha\nsolta", "aba aberta"].map {
            AppLogger.entry($0, level: .debug, file: "App/MainView.swift", function: "body", line: 7)
        }

        let result = ProblemDiagnostics.logExcerpt(from: entries.joined(separator: "\n") + "\n")

        #expect(!result.contains("solta"))
        #expect(result.hasSuffix("[MainView.swift - body: 7] aba aberta"))
    }

    @Test("Should drop a multiline entry at the end of the log")
    func dropsMultilineEntryAtTheEnd() {
        let raw = "21/12/2026 14:30 💬 [A.swift - f(): 1] evento\n21/12/2026 14:31 💬 [B.swift - g(): 2] {\n}\n"

        #expect(ProblemDiagnostics.logExcerpt(from: raw) == "21/12/2026 14:30 💬 [A.swift - f(): 1] evento")
    }

    @Test("Should drop multiline entries such as push payload dumps")
    func dropsMultilineEntries() {
        let raw = """
        21/12/2026 14:30 💬 [AppDelegate.swift - application(): 84] [AnyHashable("custom"): {
            i = "1d22ba87-7d0e-4e72-a5f6-6c59ae8654d0";
        }]
        21/12/2026 14:31 ℹ️ [FirebaseProvider.swift - log(): 33] screen_view Busca
        """

        let result = ProblemDiagnostics.logExcerpt(from: raw)

        #expect(!result.contains("AnyHashable"))
        #expect(!result.contains("1d22ba87"))
        #expect(result.contains("screen_view Busca"))
    }

    @Test("Should redact tokens and e-mail addresses")
    func redactsSensitiveValues() {
        let token = String(repeating: "ab12", count: 16)
        let raw = "21/12/2026 14:30 💬 [Push.swift - send(): 71] {\"token\":\"\(token)\",\"mail\":\"leitor@exemplo.com\"}"

        let result = ProblemDiagnostics.logExcerpt(from: raw)

        #expect(!result.contains(token))
        #expect(!result.contains("leitor@exemplo.com"))
    }

    @Test("Should keep only the most recent entries")
    func keepsMostRecentEntries() {
        let raw = (1...10)
            .map { "21/12/2026 14:\(String(format: "%02d", $0)) ℹ️ [A.swift - f(): 1] evento \($0)" }
            .joined(separator: "\n")

        let result = ProblemDiagnostics.logExcerpt(from: raw, maxEntries: 3)

        #expect(!result.contains("evento 7"))
        #expect(result.contains("evento 8"))
        #expect(result.contains("evento 10"))
    }

    @Test("Should truncate very long entries")
    func truncatesLongEntries() {
        let raw = "21/12/2026 14:30 ℹ️ [A.swift - f(): 1] " + String(repeating: "x", count: 1_000)

        let result = ProblemDiagnostics.logExcerpt(from: raw, maxEntryLength: 100)

        #expect(result.count < 200)
    }

    @Test("Should report an empty log")
    func emptyLog() {
        #expect(ProblemDiagnostics.logExcerpt(from: "") == ProblemDiagnostics.emptyLogMessage)
    }

    @Test("Should assemble the attachment with report, device and log")
    func attachment() {
        var report = ProblemReport()
        report.whatHappened = "Tela branca ao abrir"

        let text = ProblemDiagnostics.attachment(for: report,
                                                 device: device,
                                                 log: "linha de log",
                                                 date: Date(timeIntervalSince1970: 0))

        #expect(text.contains("Tela branca ao abrir"))
        #expect(text.contains("5.1.4 (120)"))
        #expect(text.contains("iPhone19,7"))
        #expect(text.contains("26.2"))
        #expect(text.contains("pt-BR"))
        #expect(text.contains("autorizadas"))
        #expect(text.contains("linha de log"))
    }
}
