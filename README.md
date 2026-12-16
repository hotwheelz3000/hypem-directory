# Hype Machine Directory (unofficial)

A phone-friendly directory of the music blogs Hype Machine indexes. Tapping a
blog opens it in the Hype Machine iPhone app.

- `index.html`: the page
- `fetch.py`: refreshes `blogs.json` (Python standard library only)
- `.github/workflows/update.yml`: runs `fetch.py` once a day

## iPhone app

"Blog Directory" is a native SwiftUI app that shows the same list. It reads
`blogs.json` from the web page, so it updates daily without a new build.

- `Sources/BlogDirectory/`, `Resources/`: the app, its icon and the Barlow font (SIL Open Font License)
- `BlogDirectory-Info.plist`, `xtool.yml`, `Package.swift`: name, version and build settings
- `.github/workflows/build-ipa.yml`: builds the unsigned IPA; builds of `main` go to the `latest` release

## Notes

The default order is most recently added first, like hypem.com/sites (by blog ID).

Genres come from the first page of each Hype Machine genre listing (9 blogs), so
the genre filter is a starting point, not a full list.

Not affiliated with Hype Machine.
