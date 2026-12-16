import SwiftUI

struct ContentView: View {
    @State private var store = DirectoryStore()
    @State private var search = ""
    @AppStorage("sort") private var sort = SortOrder.newBlogs
    @AppStorage("genre") private var genre = ""
    @AppStorage("country") private var country = ""
    @Environment(\.scenePhase) private var phase
    @FocusState private var searching: Bool

    private var shown: [Blog] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return sort.sorted(
            store.blogs.filter { blog in
                (query.isEmpty || blog.name.localizedStandardContains(query))
                    && (genre.isEmpty || blog.genres.contains(genre))
                    && (country.isEmpty || blog.country == country)
            })
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            filters
            results
        }
        .background(Color.black.ignoresSafeArea())
        .background(alignment: .top) { Palette.green.ignoresSafeArea(edges: .top).frame(height: 1) }
        .preferredColorScheme(.dark)
        .onChange(of: phase, initial: true) {
            if phase == .active { Task { await store.start() } }
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Blog Directory")
                .font(.barlow(.semibold, 28, .title))
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 16)
            ScrollView(.horizontal) {
                HStack(spacing: 24) {
                    ForEach(SortOrder.allCases) { tab($0) }
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.black)
        .background(Palette.green.ignoresSafeArea(edges: .top))
    }

    private func tab(_ order: SortOrder) -> some View {
        Button {
            sort = order
        } label: {
            Text(order.rawValue)
                .font(.barlow(.semibold, 18, .headline))
                .opacity(sort == order ? 1 : 0.68)
                .frame(minHeight: 44)
                .overlay(alignment: .bottom) {
                    Rectangle().frame(height: 4).opacity(sort == order ? 1 : 0)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(sort == order ? .isSelected : [])
    }

    private var filters: some View {
        VStack(spacing: 0) {
            HStack(spacing: 20) {
                menu("Genre", choices: store.genres, choice: $genre)
                menu("Country", choices: store.countries, choice: $country)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .background(Palette.darkGreen)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Palette.dim).accessibilityHidden(true)
                TextField("Search blogs", text: $search, prompt: Text("Search blogs").foregroundStyle(Palette.dim))
                    .font(.barlow(.regular, 18))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.done)
                    .focused($searching)
                if !search.isEmpty {
                    Button {
                        search = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Palette.dim)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.leading, 12)
            .frame(minHeight: 44)
            .background(Palette.field, in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
            .onTapGesture { searching = true }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private func menu(_ title: String, choices: [String], choice: Binding<String>) -> some View {
        Menu {
            Picker(title, selection: choice) {
                Text("All").tag("")
                ForEach(choices, id: \.self) { Text(label($0)).tag($0) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(choice.wrappedValue.isEmpty ? title : label(choice.wrappedValue)).lineLimit(1)
                Image(systemName: "chevron.down").imageScale(.small)
            }
            .font(.barlow(.semibold, 17, .headline))
            .foregroundStyle(.white)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(title)
        .accessibilityValue(choice.wrappedValue.isEmpty ? "All" : label(choice.wrappedValue))
    }

    private func label(_ text: String) -> String {
        text == "r&b" || text == "ebm" ? text.uppercased() : text.prefix(1).uppercased() + text.dropFirst()
    }

    // MARK: Results

    @ViewBuilder private var results: some View {
        let blogs = shown
        if store.blogs.isEmpty {
            message {
                if store.failed {
                    Text("The blog list didn't load. Check your connection.")
                    Button("Try again") { Task { await store.refresh() } }
                        .font(.barlow(.semibold, 18, .headline))
                        .foregroundStyle(Palette.green)
                        .frame(minHeight: 44)
                } else {
                    ProgressView().accessibilityLabel("Loading blogs")
                }
            }
        } else if blogs.isEmpty {
            message {
                Text("No blogs match.")
                Button("Clear search and filters") {
                    search = ""
                    genre = ""
                    country = ""
                }
                .font(.barlow(.semibold, 18, .headline))
                .foregroundStyle(Palette.green)
                .frame(minHeight: 44)
            }
        } else {
            List {
                ForEach(blogs) { blog in
                    BlogRow(blog: blog, genres: blog.genres.prefix(4).map(label).joined(separator: ", "))
                }
                Text("\(blogs.count) blogs. Unofficial. \(BuildInfo.label)")
                    .font(.barlow(.regular, 14, .footnote))
                    .foregroundStyle(Palette.dim)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.black)
                    .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.immediately)
            .refreshable { await store.refresh() }
            .id("\(sort.rawValue)|\(genre)|\(country)")
        }
    }

    private func message(@ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 12, content: content)
            .font(.barlow(.regular, 18))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct BlogRow: View {
    let blog: Blog
    let genres: String

    var body: some View {
        Button {
            Task { await open() }
        } label: {
            HStack(spacing: 12) {
                Artwork(url: blog.artwork)
                VStack(alignment: .leading, spacing: 2) {
                    Text(blog.name)
                        .font(.barlow(.medium, 20, .title3))
                        .foregroundStyle(.white)
                    Text([blog.posted, blog.country].filter { !$0.isEmpty }.joined(separator: " · "))
                        .foregroundStyle(Palette.dim)
                    if !genres.isEmpty {
                        Text(genres).foregroundStyle(Palette.dim).lineLimit(1)
                    }
                }
                .font(.barlow(.regular, 15, .subheadline))
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .listRowBackground(Color.black)
        .listRowSeparatorTint(Palette.line)
        .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
        .accessibilityHint("Opens in Hype Machine")
    }

    /// Opens the Hype Machine app; without it installed, the blog's web page.
    private func open() async {
        guard let link = blog.link else { return }
        if await !UIApplication.shared.open(link, options: [.universalLinksOnly: true]) {
            _ = await UIApplication.shared.open(link)
        }
    }
}
