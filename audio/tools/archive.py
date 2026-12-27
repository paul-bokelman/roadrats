"""Finds freely licensed audio on the Internet Archive. archive.py "query" [rows]"""
import json, sys, urllib.parse, urllib.request
q, rows = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 25
u = "https://archive.org/advancedsearch.php?" + urllib.parse.urlencode([("q", f"({q}) AND mediatype:audio AND licenseurl:*"), ("fl[]", "identifier"), ("fl[]", "title"), ("fl[]", "licenseurl"), ("fl[]", "downloads"), ("fl[]", "creator"), ("sort[]", "downloads desc"), ("rows", rows), ("output", "json")])
for d in json.load(urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "sound-search/1.0"}), timeout=60))["response"]["docs"]:
    print(d["identifier"], "|", d.get("title"), "|", d.get("licenseurl"), "|", d.get("creator"), "|", d.get("downloads"))
