"""KeyframeSequences (.rbxmx) for every clip in out/anims.json (R15: Pose names are the part names, Pose
CFrames the joint Transforms). Upper-body clips write LowerTorso as a Weight 0 pass-through so the clip under
them keeps the hips and legs (tools/kfs.py "pass"). Each clip's markers are KeyframeMarkers on the keyframe at
that time, for AnimationTrack:GetMarkerReachedSignal(name). From Steal a Ride's art/player/to_rbxmx.py.

  python3 art/anim/to_rbxmx.py [Clip ...]   -> art/anim/out/anims/<Clip>.rbxmx
"""
import json
import os
import sys
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
sys.path.insert(0, HERE)
from kfs import PRIORITY, IDENT, pose, ref  # noqa: E402
import rig  # noqa: E402

KIDS = {}
for name, p, c, a0, a1 in rig.JOINTS:
    KIDS.setdefault(p, []).append((name, c))


def marker(name):
    return (f'<Item class="KeyframeMarker" referent="{ref()}"><Properties><string name="Name">{escape(name)}</string>'
            f'<string name="Value"></string></Properties></Item>')


def write(clip, d, path):
    keyed = set(d["keyed"])
    passing = set(d["pass"])
    fps = d["fps"]
    at = {}
    for m, t in d.get("markers", {}).items():
        at.setdefault(min(len(d["frames"]) - 1, int(round(t * fps))), []).append(m)
    kfs = []
    for i, frame in enumerate(d["frames"]):
        def tree(part):
            kids = []
            for joint, child in KIDS.get(part, []):
                if joint in keyed or joint in passing:
                    sub = tree(child)
                    if joint in keyed:
                        kids.append(pose(child, frame[joint], sub))
                    elif sub:
                        kids.append(pose(child, IDENT, sub, weight=0))
            return kids
        body = pose("HumanoidRootPart", IDENT, tree("HumanoidRootPart"))
        marks = "".join(marker(m) for m in at.get(i, []))
        kfs.append(f'<Item class="Keyframe" referent="{ref()}"><Properties><string name="Name">Keyframe</string>'
                   f'<float name="Time">{i / fps:.6g}</float></Properties>{body}{marks}</Item>')
    xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">'
           f'<Item class="KeyframeSequence" referent="{ref()}"><Properties><string name="Name">{escape(clip)}</string>'
           f'<bool name="Loop">{"true" if d["loop"] else "false"}</bool>'
           f'<token name="Priority">{PRIORITY[d["priority"]]}</token></Properties>{"".join(kfs)}</Item></roblox>')
    with open(path, "w") as f:
        f.write(xml)
    return len(xml)


if __name__ == "__main__":
    only = set(sys.argv[1:])
    data = json.load(open(os.path.join(HERE, "out", "anims.json")))
    out = os.path.join(HERE, "out", "anims")
    os.makedirs(out, exist_ok=True)
    for clip, d in data.items():
        if only and clip not in only:
            continue
        n = write(clip, d, os.path.join(out, clip + ".rbxmx"))
        print(f"{clip:26s} {len(d['frames']):3d} keyframes {d['priority']:8s} {'loop' if d['loop'] else 'once'} "
              f"{n // 1024} KB markers {d.get('markers') or '-'}")
