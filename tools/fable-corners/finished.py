"""A reader who has finished every essay: writes the app's places.json into each folder given, before the test
CornerLargestTests/testHomeWithEveryEssayFinished. Two essays carry a place deep in their text, so that a page opened at
its top can be told from one put back at its place. Prints no path."""
import json, os, sys, time
essays = [p["url"] for p in json.load(open("Starter/app.json"))["pieces"] if p["kind"] == "essay" and p["status"] == "live"]
now = time.time() - 978307200    # Swift's reference date
deep = {essays[0]: "The answer points back at humans", essays[1]: "What comes next"}
book = {"places": {}, "read": {}, "seen": essays}
for i, u in enumerate(essays):   # the last of the site's order was finished last
    at = now - 86400 * (len(essays) - i)
    book["read"][u] = {"at": at, "finished": True, "end": 0.9}
    book["places"][u] = {"url": u, "key": "00000000", "path": [], "quote": deep.get(u, ""), "fraction": 0.0, "progress": 0.98, "inBack": False, "savedAt": at}
n = 0
for d in sys.argv[1:]:
    if not os.path.isdir(d): continue
    f = os.path.join(d, "Library/Application Support/ArtificialMinds")
    os.makedirs(f, exist_ok=True)
    json.dump(book, open(os.path.join(f, "places.json"), "w"))
    n += 1
print(f"CORNER {len(essays)} essays marked finished in {n} folders")
