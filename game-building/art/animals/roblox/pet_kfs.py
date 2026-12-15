# Skill copy: Writes the converted clips as KeyframeSequence .rbxmx files (uses tools/kfs.py).
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: python3 art/animals/roblox/pet_kfs.py <anims.json> <outdir>
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Write a converted animal's clips as Roblox KeyframeSequence files: tools/kfs.py's own writer, for clips that had the
frames nobody would miss left out (art/animals/roblox/to_roblox_pet.py, "at": which frame of the clip each kept one is).
  python3 art/animals/roblox/pet_kfs.py <anims.json> <outdir>"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "tools"))
import kfs  # noqa: E402

src, outdir = sys.argv[1:3]
os.makedirs(outdir, exist_ok=True)
for clip, data in json.load(open(src)).items():
    path = os.path.join(outdir, clip + ".rbxmx")
    kfs.write(clip, data, path, "HumanoidRootPart")
    at = data.get("at")
    if at:                                   # kfs.py numbers the keyframes one after another: give each its own time
        it = iter(at)
        xml = open(path).read()
        n = len(re.findall(r'<float name="Time">', xml))
        assert n == len(at), (clip, n, len(at))
        xml = re.sub(r'<float name="Time">[^<]*</float>', lambda m: '<float name="Time">%.6g</float>' % (next(it) / data["fps"]), xml)
        open(path, "w").write(xml)
    print(clip, len(data["frames"]), "keyframes", os.path.getsize(path) // 1024, "KB")
