import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary

struct ProblemReportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme: ThemeColor
    @State private var report = ProblemReport()
    @FocusState private var isEditing: Bool

    let onSubmit: (ProblemReport) -> Void

    var body: some View {
        NavigationStack {
            Form {
                descriptionSection
                screenSection
                frequencySection
                privacySection
            }
            .scrollContentBackground(.hidden)
            .background((theme.main.background.color ?? Color.secondary).ignoresSafeArea())
            .navigationTitle("Relatar problema")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Continuar") {
                        onSubmit(report)
                        dismiss()
                    }
                    .disabled(!report.canSubmit)
                }
            }
        }
    }
}

private extension ProblemReportSheet {
    var descriptionSection: some View {
        Section {
            TextEditor(text: $report.whatHappened)
                .focused($isEditing)
                .frame(minHeight: 140)
                .accessibilityLabel("O que aconteceu")
        } header: {
            Text("O que aconteceu?")
        } footer: {
            Text("Conte com suas palavras o que você viu e o que estava fazendo. Mínimo de \(ProblemReport.minimumDescriptionLength) caracteres.")
        }
    }

    var screenSection: some View {
        Section {
            Picker("Em qual tela?", selection: $report.screen) {
                Text("Selecione").tag(ProblemReport.Screen?.none)
                ForEach(ProblemReport.Screen.allCases) { screen in
                    Text(screen.title).tag(Optional(screen))
                }
            }
        }
    }

    var frequencySection: some View {
        Section {
            Picker("Isso acontece", selection: $report.frequency) {
                ForEach(ProblemReport.Frequency.allCases) { frequency in
                    Text(frequency.title).tag(Optional(frequency))
                }
            }
            .pickerStyle(.segmented)
        } header: {
            Text("Isso acontece…")
        }
    }

    var privacySection: some View {
        Section {
            EmptyView()
        } footer: {
            Text("""
            O e-mail seguirá com um anexo técnico: versão do app, modelo do aparelho, versão do iOS e os \
            últimos registros do app. Nenhum dado pessoal é incluído e você poderá revisar tudo antes de enviar.
            """)
        }
    }
}

#Preview {
    ProblemReportSheet { _ in }
        .environment(\.theme, ThemeColor())
}
