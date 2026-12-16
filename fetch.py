"""Refresh blogs.json and songs.json from Hype Machine. Standard library only.

Songs are only re-fetched for blogs that posted since the last run, and
genres once a week, so a normal daily run makes very few requests.
"""
import json, os, re, sys, time
from urllib.error import HTTPError
from urllib.parse import quote, quote_plus
from urllib.request import Request, urlopen

API = os.environ.get("HYPEM_API", "https://api.hypem.com/v2")
WEB = os.environ.get("HYPEM_WEB", "https://hypem.com")
DELAY = float(os.environ.get("HYPEM_DELAY", "1"))
MIN_BLOGS = int(os.environ.get("HYPEM_MIN_BLOGS", "100"))
SONGS_PER_BLOG = 8
GENRE_MAX_AGE = 7 * 86400
MAX_PAGES = 40

GENRES = [
    "rap", "hip hop", "r&b", "soul", "funk", "jazz", "electronic", "house",
    "techno", "dance", "pop", "indie", "indie pop", "indie rock", "indie folk",
    "alternative", "rock", "classic rock", "punk rock", "post-punk",
    "power pop", "noise rock", "psychedelic", "psychedelic rock", "shoegaze",
    "dreampop", "lo-fi", "folk", "singer-songwriter", "country", "alt-country",
    "ambient", "experimental", "instrumental", "avant-garde", "drone", "noise",
    "industrial", "darkwave", "ebm", "hardcore", "80s", "female vocalist",
]


def get(url, tries=3):
    for n in range(tries):
        time.sleep(DELAY)
        try:
            req = Request(url, headers={"User-Agent": "hypem-directory (personal, daily)"})
            with urlopen(req, timeout=30) as r:
                return r.read().decode("utf-8", "replace")
        except HTTPError as e:
            if e.code == 404:
                return None
            err = e
        except OSError as e:
            err = e
        time.sleep(DELAY * 5 * (n + 1))
    raise RuntimeError("%s: %s" % (url, err))


def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def save(path, data):
    with open(path + ".tmp", "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
    os.replace(path + ".tmp", path)


def genre_sites(genre):
    """Return {blog id: url slug} for every blog listed under a genre."""
    found = {}
    for page in range(1, MAX_PAGES + 1):
        html = get("%s/sites/tags/%s/%d" % (WEB, quote(genre, safe=""), page))
        pairs = re.findall(r'href="/site/([^"]+?)/(\d+)/?"', html or "")
        new = {int(i): s for s, i in pairs if int(i) not in found}
        if not new:
            break
        found.update(new)
    return found


def main():
    now = int(time.time())
    old = load("blogs.json")
    old_blogs = {b["id"]: b for b in old.get("blogs", [])}
    songs = load("songs.json")

    raw = json.loads(get(API + "/blogs?page=1&count=1000") or "[]")
    if len(raw) < MIN_BLOGS:
        sys.exit("Only %d blogs came back; keeping the old files." % len(raw))

    tags = {i: list(b["genres"]) for i, b in old_blogs.items()}
    slugs = {i: b["slug"] for i, b in old_blogs.items()}
    genres_at = old.get("genres_at", 0)
    if now - genres_at > GENRE_MAX_AGE:
        failed = 0
        for g in GENRES:
            try:
                sites = genre_sites(g)
            except RuntimeError as e:
                failed += 1
                print("genre kept as is:", e)
                if failed == 3:
                    print("giving up on genres for this run")
                    break
                continue
            for i in tags:
                tags[i] = [t for t in tags[i] if t != g]
            for i, slug in sites.items():
                tags.setdefault(i, []).append(g)
                slugs[i] = slug
            print("genre %-18s %d blogs" % (g, len(sites)))
        if not failed:
            genres_at = now

    blogs, failed = [], 0
    for r in raw:
        i, name = r["siteid"], r["sitename"].strip()
        image = r.get("blog_image_small") or ""
        if not image or image.endswith("/default.png"):
            image = r.get("blog_image") or ""
        last = r.get("last_posted") or 0
        before = old_blogs.get(i)
        key = str(i)
        fresh = (key in songs and before and before["last"] == last
                 and not before.get("retry"))
        retry = not fresh
        if not fresh and failed < 5:
            try:
                items = json.loads(get("%s/blogs/%d/tracks?page=1&count=%d"
                                       % (API, i, SONGS_PER_BLOG)) or "[]")
                songs[key] = [{
                    "id": t["itemid"], "artist": t.get("artist") or "",
                    "title": t.get("title") or "", "art": t.get("thumb_url") or "",
                    "on": t.get("rel_tracks") or [],
                } for t in items]
                retry = False
            except (RuntimeError, ValueError, KeyError, TypeError) as e:
                failed += 1
                print("songs kept as is:", e)
        blogs.append({
            "id": i, "name": name, "site": r.get("siteurl") or "",
            "slug": slugs.get(i) or quote_plus(name.lower().replace("/", "")),
            "country": (r.get("region_name") or "").split(",")[-1].strip(),
            "followers": r.get("followers") or 0,
            "tracks": r.get("total_tracks") or 0,
            "last": last, "image": image,
            "genres": [g for g in GENRES if g in tags.get(i, [])],
        })
        if retry:
            blogs[-1]["retry"] = True

    ids = {str(b["id"]) for b in blogs}
    save("songs.json", {k: v for k, v in songs.items() if k in ids})
    save("blogs.json", {"updated": now,
                        "genres_at": genres_at, "blogs": blogs})
    print("%d blogs saved, %d song lookups failed" % (len(blogs), failed))


if __name__ == "__main__":
    main()
