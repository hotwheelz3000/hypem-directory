import SwiftUI

/// Blog artwork, kept in memory so rows don't flash while scrolling.
struct Artwork: View {
    let url: URL?
    @State private var image: UIImage?

    @MainActor private static let cache = NSCache<NSURL, UIImage>()

    var body: some View {
        Palette.field
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                }
            }
            .frame(width: 56, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .accessibilityHidden(true)
            .task(id: url) { await load() }
    }

    private func load() async {
        guard let url else { return }
        if let saved = Self.cache.object(forKey: url as NSURL) {
            image = saved
            return
        }
        image = nil
        guard let (data, _) = try? await URLSession.shared.data(from: url),
            let loaded = UIImage(data: data), !Task.isCancelled
        else { return }
        Self.cache.setObject(loaded, forKey: url as NSURL)
        image = loaded
    }
}
