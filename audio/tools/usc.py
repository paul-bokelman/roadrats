"""The USC film-effects libraries (Gold, Red, Sunset Editorial), given out as CC0 on the Internet Archive.
usc.py index            lists every file in src/raw/usc_index.tsv
usc.py find REGEX...    searches the names
usc.py get REGEX...     downloads what matches into src/raw/usc/"""
import json, os, re, sys, urllib.parse, urllib.request
from concurrent.futures import ThreadPoolExecutor
RAW = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "raw")
INDEX = os.path.join(RAW, "usc_index.tsv")
def fetch(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "sound-search/1.0"}), timeout=120).read()
def rows():
    return [l.rstrip("\n").split("\t") for l in open(INDEX)]
def slug(item, name):
    return re.sub(r"[^A-Za-z0-9]+", "_", item.replace("GOLD_TAPE", "G").replace("Red_Library", "R").replace("SSE_Library", "S") + "__" + os.path.basename(name)[:-4])[:110] + ".wav"
if __name__ == "__main__":
    os.makedirs(os.path.join(RAW, "usc"), exist_ok=True)
    if sys.argv[1] == "index":
        q = urllib.parse.urlencode([("q", "collection:usc-sound-effect-archive"), ("fl[]", "identifier"), ("rows", 400), ("output", "json")])
        items = sorted(d["identifier"] for d in json.loads(fetch("https://archive.org/advancedsearch.php?" + q))["response"]["docs"])
        def one(i):
            d = json.loads(fetch("https://archive.org/metadata/" + i))
            return [(i, f["name"], f.get("length", "?"), d["metadata"].get("licenseurl", "?")) for f in d["files"] if f["source"] == "original" and f["name"].lower().endswith(".wav")]
        with ThreadPoolExecutor(6) as ex: found = [r for part in ex.map(one, items) for r in part]
        open(INDEX, "w").writelines("\t".join(r) + "\n" for r in found)
        print(len(items), "items", len(found), "files", {r[3] for r in found})
    else:
        hits = [r for r in rows() if any(re.search(p, r[0] + "/" + r[1], re.I) for p in sys.argv[2:])]
        if sys.argv[1] == "find":
            for r in hits: print(r[0].replace("_Library", "").replace("GOLD_TAPE", "G"), "|", r[1], "|", r[2])
        else:
            def get(r):
                out = os.path.join(RAW, "usc", slug(r[0], r[1]))
                if not os.path.exists(out):
                    data = fetch("https://archive.org/download/" + r[0] + "/" + urllib.parse.quote(r[1]))
                    open(out, "wb").write(data)
                return os.path.basename(out)
            with ThreadPoolExecutor(5) as ex:
                for o in ex.map(get, hits): print(o)
