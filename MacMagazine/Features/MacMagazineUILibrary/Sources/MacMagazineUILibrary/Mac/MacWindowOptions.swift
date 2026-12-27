/// How a window of the app looks and opens on a Mac.
public struct MacWindowOptions: Sendable {
    /// Identifies the window when saving its position and size.
    let name: String
    let showsButtons: Bool
    let opensProportionalToScreen: Bool

    public static let main = MacWindowOptions(name: "MacMagazineWindow", showsButtons: true, opensProportionalToScreen: true)
    public static let settings = MacWindowOptions(
        name: "MacMagazineSettingsWindow",
        showsButtons: false,
        opensProportionalToScreen: false
    )
}
