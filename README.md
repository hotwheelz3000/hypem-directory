# Hype Machine Directory (unofficial)

A phone-friendly directory of the music blogs Hype Machine indexes. Tapping a
blog or song opens that blog in the Hype Machine iPhone app.

- `index.html`: the page; loads a blog's songs live from Hype Machine when you tap Songs
- `fetch.py`: refreshes `blogs.json` (Python standard library only)
- `.github/workflows/update.yml`: runs `fetch.py` once a day

Hype Machine's app only accepts links to blogs, Latest and Popular, so a song
opens its blog's page in the app rather than the song itself.

Genres come from the first page of each Hype Machine genre listing (9 blogs), so
the genre filter is a starting point, not a full list.

Not affiliated with Hype Machine.
