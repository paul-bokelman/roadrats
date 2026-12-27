"""Finds sounds on Wikimedia Commons with their licence. commons.py "tiger growl" ["another search" ...]"""
import json, re, sys, urllib.parse, urllib.request
API = "https://commons.wikimedia.org/w/api.php?"
def ask(**q):
    q.update(format="json", action="query")
    r = urllib.request.Request(API + urllib.parse.urlencode(q), headers={"User-Agent": "sound-search/1.0"})
    return json.load(urllib.request.urlopen(r, timeout=40))
for words in sys.argv[1:]:
    print("==", words)
    d = ask(generator="search", gsrsearch=f"filetype:audio {words}", gsrnamespace=6, gsrlimit=25, prop="imageinfo", iiprop="url|size|extmetadata", iiextmetadatafilter="LicenseShortName|Artist|ImageDescription")
    for p in sorted(d.get("query", {}).get("pages", {}).values(), key=lambda p: p["index"]):
        i = p["imageinfo"][0]; m = i["extmetadata"]
        t = lambda k: re.sub(r"<[^>]+>|\s+", " ", m.get(k, {}).get("value", "")).strip()[:90]
        print(f"{p['title'][5:]} | {i.get('duration', 0):.0f}s | {t('LicenseShortName')} | {t('Artist')} | {t('ImageDescription')} | {i['url']}")
