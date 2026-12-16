# Hype Machine Directory (unofficial)

A phone-friendly directory of the music blogs Hype Machine indexes. Tapping a
blog or song opens that blog in the Hype Machine iPhone app.

- `index.html`: the page
- `fetch.py`: refreshes `blogs.json` and `songs.json` (Python standard library only)
- `.github/workflows/update.yml`: runs `fetch.py` once a day

Hype Machine's app only accepts links to blogs, Latest and Popular, so a song
opens its blog's page in the app rather than the song itself.

Not affiliated with Hype Machine.
