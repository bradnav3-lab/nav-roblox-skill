"""The world shops' clips (prompt 13, 2026-11-11; docs/SHOPS.md): Surge takes (art/anim/gen.py) cut and retimed with
lib.baked, never re-posed. One clip: the budget was two and the quench and the hand-back reuse Cut_TorchLight and
Cut_Proud.
"""
from lib import baked

# Smith_Hammer: "A person stands at a workbench and hammers on it with a hammer in the right hand, raising the
# hammer above the shoulder and striking down hard three times, while the left hand holds a piece of metal steady
# on the bench." Take 1 of 4: the only one with three full strikes (the right hand comes down 1.55, 1.66 and 1.94
# studs from over the shoulder, at 1.23, 2.5 and 3.77 s; take 2 has two half-swings of 0.6, take 4 one, take 3
# none), the hand 2 studs out in front at each blow, the hips still (0.03 studs of drift), bent over the work.
# Cut from 0.3 s and quickened a little so the three blows land 0.9 s apart (Hit1, Hit2, Hit3: the forge cutscene's
# sparks and rings are timed to them, Shared/Cutscenes/shop_forge), ending just past the last blow: the game holds it.
baked("Smith_Hammer", "Smith_Hammer_1", 2.85, [(0, 0.3), (0.85, 1.23), (1.75, 2.5), (2.65, 3.77), (2.85, 3.97)],
      markers={"Hit1": 0.85, "Hit2": 1.75, "Hit3": 2.65, "End": 2.85},
      note="AI (Surge): three hammer blows on the anvil, the left hand steadying the work")
