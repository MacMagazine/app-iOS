/// How a window of the app looks and opens on a Mac.
public struct MacWindowOptions: Sendable {
    /// Identifies the window when saving its position and size.
    let name: String
    /// Shown in the Window menu. The name of the app is used when there is none.
    let title: String?
    let showsButtons: Bool
    let opensProportionalToScreen: Bool
    let hasSidebar: Bool

    public static let main = MacWindowOptions(
        name: "MacMagazineMain",
        title: nil,
        showsButtons: true,
        opensProportionalToScreen: true,
        hasSidebar: true
    )
    public static let settings = MacWindowOptions(
        name: "MacMagazineSettingsWindow",
        title: "Ajustes",
        showsButtons: false,
        opensProportionalToScreen: false,
        hasSidebar: false
    )
}
