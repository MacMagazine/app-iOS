import SwiftUI

public struct FavoriteShareGlassContainer<FavoriteView: View, ShareView: View>: View {
    let favoriteView: FavoriteView
    let shareView: ShareView

    public init(
        favoriteView: FavoriteView,
        shareView: ShareView
    ) {
        self.favoriteView = favoriteView
        self.shareView = shareView
    }

    public var body: some View {
        HStack(spacing: 10) {
            favoriteView.buttonWithGlassEffect()
            shareView.buttonWithGlassEffect()
        }
        .imageScale(.large)
        // The circles have a fixed size, so the icons can't grow with the text.
        .dynamicTypeSize(.large)
        .padding(.top, 10)
        .padding(.trailing, 10)
    }
}
