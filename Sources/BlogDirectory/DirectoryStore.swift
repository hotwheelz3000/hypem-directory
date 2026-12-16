import Foundation
import Observation

/// Loads the blog list that the repo's daily update publishes, and keeps the last
/// copy on the phone so the app opens instantly and works offline.
@MainActor
@Observable
final class DirectoryStore {
    private(set) var blogs: [Blog] = []
    private(set) var genres: [String] = []
    private(set) var countries: [String] = []
    private(set) var failed = false

    private var checked = Date.distantPast
    private let source = URL(string: "https://hotwheelz3000.github.io/hypem-directory/blogs.json")
    private let cache = URL.cachesDirectory.appending(path: "blogs.json")

    func start() async {
        if blogs.isEmpty, let data = try? Data(contentsOf: cache) { try? show(data) }
        if Date().timeIntervalSince(checked) > 3600 { await refresh() }
    }

    func refresh() async {
        guard let source else { return }
        failed = false
        do {
            let request = URLRequest(url: source, cachePolicy: .reloadRevalidatingCacheData)
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            try show(data)
            checked = Date()
            try? data.write(to: cache, options: .atomic)
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            failed = true
        }
    }

    private func show(_ data: Data) throws {
        blogs = try JSONDecoder().decode(Directory.self, from: data).blogs
        genres = Set(blogs.flatMap(\.genres)).sorted()
        countries = Set(blogs.map(\.country)).filter { !$0.isEmpty }.sorted()
    }
}
