import SwiftUI

/// The report sheet when it is not opened from the settings, sending the report once the sheet is closed.
struct ProblemReportFlow: View {
    @State private var report: ProblemReport?

    var body: some View {
        ProblemReportSheet { report = $0 }
            .onDisappear {
                guard let report else { return }
                Task { await AboutViewModel().send(report) }
            }
    }
}
