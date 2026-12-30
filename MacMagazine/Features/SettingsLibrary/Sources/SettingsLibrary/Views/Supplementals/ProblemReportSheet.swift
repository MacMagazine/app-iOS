import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary

struct ProblemReportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme: ThemeColor
    @State private var report = ProblemReport()
    @FocusState private var isEditing: Bool
    @State private var editorFrame = CGRect.zero

    private let isOnMac = ProcessInfo.processInfo.isiOSAppOnMac

    let onSubmit: (ProblemReport) -> Void

    var body: some View {
        NavigationStack {
            Form {
                descriptionSection
                screenSection
                frequencySection
            }
            .scrollContentBackground(isOnMac ? .automatic : .hidden)
            .scrollEdgeEffectHidden(isOnMac)
            .contentMargins(.top, isOnMac ? 20 : nil, for: .scrollContent)
            .background((theme.main.background.color ?? Color.secondary).ignoresSafeArea())
            .navigationTitle("Relatar problema")
            .navigationBarTitleDisplayMode(isOnMac ? .inline : .large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                        .keyboardShortcut(.cancelAction)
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
        .simultaneousGesture(dismissKeyboardGesture, isEnabled: isEditing)
    }
}

private extension ProblemReportSheet {
    // Form rows swallow plain taps, and taps inside the editor must keep the keyboard open.
    // Enabled only while editing: an always-on gesture stops the menu pickers from opening.
    var dismissKeyboardGesture: some Gesture {
        SpatialTapGesture(coordinateSpace: .global)
            .onEnded { tap in
                if !editorFrame.contains(tap.location) {
                    isEditing = false
                }
            }
    }

    var descriptionSection: some View {
        Section {
            TextEditor(text: $report.whatHappened)
                .focused($isEditing)
                .frame(minHeight: 140)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { editorFrame = $0 }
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
        } footer: {
            Text("""
            O e-mail seguirá com um anexo técnico: versão do app, modelo do aparelho, versão do sistema e os \
            últimos registros do app. Nenhum dado pessoal é incluído e você poderá revisar tudo antes de enviar.
            """)
        }
    }
}

#Preview {
    ProblemReportSheet { _ in }
        .environment(\.theme, ThemeColor())
}
