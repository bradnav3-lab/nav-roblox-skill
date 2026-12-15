# Skill copy: Writes the animal lab, an empty local place where new art is tried before the real place.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: python3 art/lab/make_lab.py
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Write the animal lab: art/lab/animal_lab.rbxlx, an empty local place of our own (a grey baseplate and a light),
where new art is tried before the real place (CLAUDE.md: "New art is tried in a separate lab place before the real
one"). It has no place id and is never published. Studio opens it with the MCP's open_place (file_path); the tools in
art/animals/roblox/ find it by its name (animal_lab). Written fresh when missing; an existing lab is left alone.

  python3 art/lab/make_lab.py"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
PATH = os.path.join(HERE, "animal_lab.rbxlx")
XML = """<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">
<Item class="Workspace" referent="RBX0"><Properties><string name="Name">Workspace</string></Properties>
<Item class="Part" referent="RBX1"><Properties><string name="Name">Ground</string><bool name="Anchored">true</bool>
<CoordinateFrame name="CFrame"><X>0</X><Y>-0.5</Y><Z>0</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>
<Vector3 name="size"><X>400</X><Y>1</Y><Z>400</Z></Vector3>
<Color3uint8 name="Color3uint8">%d</Color3uint8>
<token name="Material">256</token><token name="TopSurface">0</token><token name="BottomSurface">0</token>
</Properties></Item>
<Item class="SpawnLocation" referent="RBX2"><Properties><string name="Name">Spawn</string><bool name="Anchored">true</bool>
<CoordinateFrame name="CFrame"><X>0</X><Y>0.5</Y><Z>30</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>
<Vector3 name="size"><X>6</X><Y>1</Y><Z>6</Z></Vector3><bool name="Neutral">true</bool>
<token name="TopSurface">0</token><token name="BottomSurface">0</token>
</Properties></Item>
</Item>
<Item class="Lighting" referent="RBX3"><Properties><string name="Name">Lighting</string><float name="ClockTime">13.5</float>
<token name="Technology">2</token><float name="Brightness">2.5</float></Properties></Item>
</roblox>
""" % 0xFF97B672   # a mid grey-green ground, packed as Roblox writes Color3uint8
if os.path.exists(PATH):
    print("the lab is already there:", PATH)
else:
    with open(PATH, "w") as fh:
        fh.write(XML)
    print("wrote", PATH)
