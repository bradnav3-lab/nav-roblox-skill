"""Clips made with AI motion: art/anim/gen.py asks Kimodo (on the Modal GPU) for takes, retarget.py puts each on
the R15 rig, and the take picked from the contact sheets is registered here with lib.baked: cut, retimed and given
markers like the owner's hand-made clips, never re-posed (docs/ANIM_VFX_GUIDE.md 1.8). Each entry names its take
(art/anim/baked/<take>.json), the prompt that made it and why it was kept.
"""
from lib import baked

# ------------------------------------------------------------------ the pilot (2026-11-04)
# Three clips to prove the tool, tried on the owner's character with /eb anim. Not wired into play yet.

# "A person stands confidently in place, breathing calmly and shifting their weight slightly from one foot to the
# other." Take 3 of 4: the calmest weight shift, and the cleanest loop (4.67 s, seam cost 0.10; the others 0.16 to
# 0.42). Arms hang a little bent and out, as Kimodo made every confident idle.
baked("Gen_Idle", "Gen_Idle_3", 4.666667, [(0, 0), (4.666667, 4.666667)], priority="Idle", loop=True,
      note="AI idle (Kimodo), confident weight shift")

# "A person walks forward confidently with their chest up and their arms swinging naturally." Take 4 of 4: the
# arms swing closest to the body and the loop seam is the best (cost 0.30; others 0.39 to 0.62). One stride pair
# in 1.27 s, in place (its natural pace is 2.5 studs/s). Feet slide by design (the Humanoid moves the body).
baked("Gen_Walk", "Gen_Walk_4", 1.266667, [(0, 0), (1.266667, 1.266667)], priority="Movement", loop=True,
      kind="glide", note="AI walk (Kimodo), confident, in place")

# "A person gets punched in the face, stumbles back a step, then recovers into a fighting stance." Take 4 of 4:
# the only one whose head snaps on contact (0.23 s; takes 2 and 3 react a second late, take 1 barely). Cut from
# 0.1 s so the snap lands on the clip's Hit marker; back on guard by about 1.4 s, held to 1.9 s.
baked("Gen_HitFront", "Gen_HitFront_4", 1.9, [(0, 0.1), (1.9, 2.0)], priority="Action3",
      markers={"Hit": 0.13, "End": 1.9}, note="AI hit reaction (Kimodo), punched in the face")
