import Foundation

struct Blog: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let slug: String
    let country: String
    let followers: Int
    let last: Int
    let image: String
    let genres: [String]

    /// The slug is already percent-encoded. This is a link the Hype Machine app opens.
    var link: URL? { URL(string: "https://hypem.com/site/\(slug)/\(id)") }

    /// The list has 100-pixel thumbnails; the same path without "/100" is full size.
    var artwork: URL? {
        URL(string: image.replacingOccurrences(of: "/blogs/100/", with: "/blogs/"))
    }

    var posted: String {
        guard last > 0 else { return "No posts yet" }
        let days = max(0, (Int(Date().timeIntervalSince1970) - last) / 86_400)
        switch days {
        case 0: return "Posted today"
        case ..<30: return "Posted \(days)d ago"
        case ..<365: return "Posted \(days / 30)mo ago"
        default: return "Posted \(days / 365)y ago"
        }
    }
}

struct Directory: Codable, Sendable {
    let updated: Int
    let blogs: [Blog]
}

enum SortOrder: String, CaseIterable, Identifiable {
    case newBlogs = "New blogs"
    case newPosts = "New posts"
    case followed = "Followed"
    case name = "A to Z"

    var id: Self { self }

    func sorted(_ blogs: [Blog]) -> [Blog] {
        switch self {
        case .newBlogs: return blogs.sorted { $0.id > $1.id }
        case .newPosts: return blogs.sorted { $0.last > $1.last }
        case .followed: return blogs.sorted { $0.followers > $1.followers }
        case .name: return blogs.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }
    }
}
