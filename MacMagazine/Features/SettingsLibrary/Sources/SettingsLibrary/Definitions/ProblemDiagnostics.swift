import Foundation
import MacMagazineLibrary

enum ProblemDiagnostics {
    static let fileName = "diagnostico-macmagazine.txt"
    static let emptyLogMessage = "(sem registros recentes)"

    struct Device: Equatable {
        var appVersion: String
        var build: String
        var model: String
        var system: String
        var language: String
        var notifications: String
    }

    private static let entryStartShape = Array("00/00/0000 00:00 ")
    private static let longHexPattern = "[0-9a-fA-F]{32,}"
    private static let emailPattern = "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"

    static func attachment(for report: ProblemReport,
                           device: Device,
                           log: String,
                           date: Date = .now) -> String {
        """
        MacMagazine - diagnóstico do relato de problema
        Gerado em: \(date.formatted(.iso8601))

        == Relato ==
        O que aconteceu: \(report.trimmedDescription)
        Onde aconteceu: \(report.screenTitle)
        Com que frequência: \(report.frequencyTitle)

        == App e aparelho ==
        Versão: \(device.appVersion) (\(device.build))
        Aparelho: \(device.model)
        Sistema: \(device.system)
        Idioma: \(device.language)
        Notificações: \(device.notifications)

        == Registro recente do app ==
        \(log)
        """
    }

    /// Keeps the latest single-line entries of the app log, without CloudKit noise or sensitive values.
    ///
    /// Multiline entries are dropped on purpose: they are push payload dumps that carry tracking keys.
    static func logExcerpt(from raw: String,
                           maxEntries: Int = 200,
                           maxEntryLength: Int = 400) -> String {
        // The log ends with a line break, which would make its last entry look like a multiline one.
        let lines = raw.hasSuffix("\n") ? raw.dropLast() : raw[...]
        var entries: [[Substring]] = []
        for line in lines.split(separator: "\n", omittingEmptySubsequences: false) {
            if isEntryStart(line) {
                entries.append([line])
            } else if !entries.isEmpty {
                entries[entries.count - 1].append(line)
            }
        }

        let kept = entries
            .filter { $0.count == 1 }
            .map { String($0[0]) }
            .filter { !isUnchangedStatus($0) }
            .suffix(maxEntries)
            .map { redact(String($0.prefix(maxEntryLength))) }

        return kept.isEmpty ? emptyLogMessage : kept.joined(separator: "\n")
    }

    private static func isEntryStart(_ line: Substring) -> Bool {
        let characters = Array(line.prefix(entryStartShape.count))
        guard characters.count == entryStartShape.count else { return false }
        return zip(characters, entryStartShape).allSatisfy { character, shape in
            shape == "0" ? character.isASCII && character.isNumber : character == shape
        }
    }

    private static func isUnchangedStatus(_ line: String) -> Bool {
        guard let range = line.range(of: "database status: from ") else { return false }
        let parts = line[range.upperBound...].components(separatedBy: " to ")
        return parts.count == 2 && parts[0] == parts[1]
    }

    private static func redact(_ text: String) -> String {
        text
            .replacingOccurrences(of: longHexPattern, with: "<removido>", options: .regularExpression)
            .replacingOccurrences(of: emailPattern, with: "<e-mail removido>", options: .regularExpression)
    }
}
