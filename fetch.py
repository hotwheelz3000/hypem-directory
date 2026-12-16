"""Refresh blogs.json from Hype Machine. Standard library only.

Hype Machine refuses quick bursts of requests, so this asks slowly, checks
each genre about once a week, and stops at the first refusal. Whatever is left
is picked up on the next daily run. Songs are loaded live by index.html.
"""
import json, os, re, sys, time
from urllib.parse import quote, quote_plus
from urllib.request import Request, urlopen

API = os.environ.get("HYPEM_API", "https://api.hypem.com/v2")
WEB = os.environ.get("HYPEM_WEB", "https://hypem.com")
DELAY = float(os.environ.get("HYPEM_DELAY", "15"))
MIN_BLOGS = int(os.environ.get("HYPEM_MIN_BLOGS", "100"))
GENRE_MAX_AGE = 6.5 * 86400

GENRES = [
    "rap", "hip hop", "r&b", "soul", "funk", "jazz", "electronic", "house",
    "techno", "dance", "pop", "indie", "indie pop", "indie rock", "indie folk",
    "alternative", "rock", "classic rock", "punk rock", "post-punk",
    "power pop", "noise rock", "psychedelic", "psychedelic rock", "shoegaze",
    "dreampop", "lo-fi", "folk", "singer-songwriter", "country", "alt-country",
    "ambient", "experimental", "instrumental", "avant-garde", "drone", "noise",
    "industrial", "darkwave", "ebm", "hardcore", "80s", "female vocalist",
]


def get(url):
    req = Request(url, headers={"User-Agent": "hypem-directory (personal, daily)"})
    with urlopen(req, timeout=30) as r:
        return r.read().decode("utf-8", "replace")


def load_old():
    try:
        with open("blogs.json", encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def main():
    now = int(time.time())
    old = load_old()
    old_blogs = {b["id"]: b for b in old.get("blogs", [])}

    raw = json.loads(get(API + "/blogs?page=1&count=1000"))
    if len(raw) < MIN_BLOGS:
        sys.exit("Only %d blogs came back; keeping the old file." % len(raw))

    tags = {i: set(b["genres"]) for i, b in old_blogs.items()}
    slugs = {i: b["slug"] for i, b in old_blogs.items()}
    checked = old.get("genres_checked", {})
    for g in GENRES:
        if now - checked.get(g, 0) < GENRE_MAX_AGE:
            continue
        time.sleep(DELAY)
        try:
            html = get("%s/sites/tags/%s" % (WEB, quote(g, safe="")))
        except OSError as e:
            print("stopped at %s, will continue next run: %s" % (g, e))
            break
        sites = {int(i): s for s, i in
                 re.findall(r'href="/site/([^"]+?)/(\d+)/?"', html)}
        for have in tags.values():
            have.discard(g)
        for i, slug in sites.items():
            tags.setdefault(i, set()).add(g)
            slugs[i] = slug
        checked[g] = now
        print("%-18s %d blogs" % (g, len(sites)))

    blogs = []
    for r in raw:
        i, name = r["siteid"], r["sitename"].strip()
        image = r.get("blog_image_small") or ""
        if not image or image.endswith("/default.png"):
            image = r.get("blog_image") or ""
        blogs.append({
            "id": i, "name": name,
            "slug": slugs.get(i) or quote_plus(name.lower().replace("/", "")),
            "country": (r.get("region_name") or "").split(",")[-1].strip(),
            "followers": r.get("followers") or 0,
            "tracks": r.get("total_tracks") or 0,
            "last": r.get("last_posted") or 0, "image": image,
            "genres": [g for g in GENRES if g in tags.get(i, ())],
        })

    with open("blogs.json.tmp", "w", encoding="utf-8") as f:
        json.dump({"updated": now, "genres_checked": checked, "blogs": blogs},
                  f, ensure_ascii=False, separators=(",", ":"))
    os.replace("blogs.json.tmp", "blogs.json")
    print("%d blogs saved" % len(blogs))


if __name__ == "__main__":
    main()
