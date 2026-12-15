# Skill copy: Writes Roblox KeyframeSequence (.rbxmx) files from a converted animation JSON.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: python3 tools/kfs.py <anims.json> <outdir> [rootPart]
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Write Roblox KeyframeSequence files (.rbxmx) from a converted animation JSON.

  python3 tools/kfs.py <anims.json> <outdir> [rootPart]

anims.json (see art/frog/to_roblox.py): {clip: {fps, loop, priority, part, bones, parents, frames}}.
Pose tree: <rootPart> > <part> > bones nested by parent. Bone poses carry Bone.Transform values.
Optional "constant": keyframe indices whose poses hold until the next keyframe (EasingStyle
Constant) instead of blending into it: a jump cut (the gecko's tail vanishing at the drop).
Optional "pass": ancestor bones a clip doesn't animate but whose children it does (a face clip's
head under the chest). They are written as Weight 0 poses: Roblox needs them to find the
children, and at Weight 0 they leave those bones to the other playing clips (checked in Studio).
"""
import json, os, sys
from xml.sax.saxutils import escape

PRIORITY = {"Idle": 0, "Movement": 1, "Action": 2, "Action2": 3, "Action3": 4, "Action4": 5, "Core": 1000}
IDENT = [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1]
_ref = [0]


def ref():
    _ref[0] += 1
    return f"RBX{_ref[0]}"


def cframe(c):
    keys = ["X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"]
    return '<CoordinateFrame name="CFrame">' + "".join(f"<{k}>{v:.6g}</{k}>" for k, v in zip(keys, c)) + "</CoordinateFrame>"


def pose(name, c, children, weight=1, easing=0):
    return (f'<Item class="Pose" referent="{ref()}"><Properties><string name="Name">{escape(name)}</string>'
            f'{cframe(c)}<token name="EasingDirection">0</token><token name="EasingStyle">{easing}</token>'
            f'<float name="Weight">{weight}</float></Properties>{"".join(children)}</Item>')


def write(clip, data, path, root):
    kids = {}
    passing = set(data.get("pass", []))
    for b in data.get("pass", []) + data["bones"]:
        kids.setdefault(data["parents"][b], []).append(b)

    constant = set(data.get("constant", []))

    def tree(name, frame, easing):
        return pose(name, frame.get(name, IDENT), [tree(k, frame, easing) for k in kids.get(name, [])],
                    0 if name in passing else 1, easing)

    fps = data["fps"]
    kfs = []
    for i, frame in enumerate(data["frames"]):
        top = [tree(b, frame, 1 if i in constant else 0) for b in kids.get(data["part"], [])]
        body = pose(root, IDENT, [pose(data["part"], IDENT, top)])
        kfs.append(f'<Item class="Keyframe" referent="{ref()}"><Properties><string name="Name">Keyframe</string>'
                   f'<float name="Time">{i / fps:.6g}</float></Properties>{body}</Item>')
    xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">'
           f'<Item class="KeyframeSequence" referent="{ref()}"><Properties><string name="Name">{escape(clip)}</string>'
           f'<bool name="Loop">{"true" if data["loop"] else "false"}</bool>'
           f'<token name="Priority">{PRIORITY[data["priority"]]}</token></Properties>{"".join(kfs)}</Item></roblox>')
    with open(path, "w") as f:
        f.write(xml)
    return len(xml)


if __name__ == "__main__":
    src, outdir = sys.argv[1], sys.argv[2]
    root = sys.argv[3] if len(sys.argv) > 3 else "HumanoidRootPart"
    os.makedirs(outdir, exist_ok=True)
    for clip, data in json.load(open(src)).items():
        n = write(clip, data, os.path.join(outdir, clip + ".rbxmx"), root)
        print(clip, len(data["frames"]), "keyframes", n // 1024, "KB")
