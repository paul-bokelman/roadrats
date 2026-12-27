"""bridge_32m.json (art/events) as a BridgePlan resource: events_plan.py in.json out.tres"""
import json, sys

rows = json.load(open(sys.argv[1]))
rows.sort(key=lambda r: r["transform"][2][3])
num = lambda v: f"{v:.4f}".rstrip("0").rstrip(".")
places = []
for row in rows:
    m = row["transform"]
    places += [m[r][c] for r in range(3) for c in range(4)]
with open(sys.argv[2], "w") as out:
    out.write('[gd_resource type="Resource" script_class="BridgePlan" format=3]\n\n[ext_resource type="Script" path="res://events/bridge_plan.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n')
    out.write("parts = PackedStringArray(%s)\n" % ", ".join('"%s"' % r["part"] for r in rows))
    out.write("bays = PackedInt32Array(%s)\n" % ", ".join(str(r["bay"] if r["bay"] is not None else -1) for r in rows))
    out.write("places = PackedFloat32Array(%s)\n" % ", ".join(num(v) for v in places))
