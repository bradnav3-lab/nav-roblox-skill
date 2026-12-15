"""The Surge takes for the 2026-12-04 overhaul of Tide, Stone, Flame, Gust and Sand (the user: new Surge clips for the
four's 20 skills and 16 M1 punches; Sand "all of it"). Every batch is written here with its prompt before it is made,
and a batch whose takes are already on disk is never made again.

  python3 art/anim/arts_takes.py list              every batch, and whether its takes are on disk
  python3 art/anim/arts_takes.py run [name ...]    make the missing ones, one after another (art/anim/gen.py make:
                                                   Surge on the Modal GPU, cfg 3.5, six takes each)

Prompts follow docs/ANIM_VFX_GUIDE.md 1.9: "A kung fu fighter stands facing forward ...", one move a prompt, a strike
held at the target, "keeping the feet planted", never "whip" or "twist". Each take lands in art/anim/gen/<name>/,
on R15 in art/anim/baked/<name>_<k>.json, with a sheet in art/anim/out/review/<name>_<k>_take.png. Which take each
clip is cut from is written in art/anim/c_art_<power>.py.
"""
import glob
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
F = "A kung fu fighter stands facing forward"
HOLD = "holding the arm locked out at the target for a moment, keeping the feet planted"
PLANT = "keeping the feet planted"

# name: (seconds, prompt)
BATCHES = {
    # ------------------------------------------------------------------ Flame: long, low, straight lines
    "Gen_FlM1": (1.2, f"{F} in a fighting stance and throws a single fast left straight punch straight ahead at head "
                      f"height, {HOLD}."),
    "Gen_FlM2": (1.3, f"{F} in a fighting stance and throws a single fast right cross punch a little to the right of "
                      f"centre at head height, {HOLD}."),
    "Gen_FlM3": (1.4, f"{F} in a fighting stance, dips low and throws a single rising left uppercut that finishes with "
                      f"the fist above the head, holding the fist up for a moment, {PLANT}."),
    "Gen_FlM4": (1.7, f"{F} in a fighting stance and throws a single powerful right side kick out at waist height, "
                      "holding the leg stretched out for a moment, then lands back in the stance."),
    "Gen_FlZ": (2.0, f"{F}, draws the right fist far back beside the hip while crouching low, then throws a single "
                     f"huge right straight punch forward at chest height, {HOLD}."),
    "Gen_FlZb": (2.0, f"{F}, snaps a quick left jab, then lunges into a deep front stance and drives a huge right "
                      f"straight punch forward at chest height, {HOLD}."),
    "Gen_FlX": (2.0, f"{F}, cups both hands together beside the right hip as if holding a ball, then thrusts both "
                     "palms straight forward at chest height, holding both arms locked out at the target for a "
                     f"moment, {PLANT}."),
    "Gen_FlC": (2.0, f"{F}, crouches low crossing both arms in front of the chest, then bursts upright and throws "
                     f"both arms out wide to the sides with the chest lifted, holding the wide pose for a moment, "
                     f"{PLANT}."),
    "Gen_FlV": (3.4, f"{F} in a wide low horse stance, slowly draws both fists down beside the hips with tense "
                     "shaking arms, then heaves both arms up high above the head with open palms and holds the pose "
                     f"with the arms raised, {PLANT}."),
    "Gen_FlF": (1.6, "A person facing forward crouches, then bursts forward into a fast low sprint with both arms "
                     "thrust straight back behind the body, leaning far forward."),
    # ------------------------------------------------------------------ Tide: flowing, circular, open palms
    "Gen_TiM1": (1.3, f"{F} and sweeps the right arm across the body from right to left in a smooth fast open-palm "
                      f"strike at chest height, holding the arm out for a moment, {PLANT}."),
    "Gen_TiM2": (1.3, f"{F} and sweeps the left arm across the body from left to right in a smooth fast open-palm "
                      f"strike at chest height, holding the arm out for a moment, {PLANT}."),
    "Gen_TiM3": (1.4, f"{F}, draws both hands back to the chest, then pushes both open palms straight forward at "
                      f"chest height, holding both arms locked out for a moment, {PLANT}."),
    "Gen_TiM4": (1.8, f"{F}, swings both arms up in a big circle overhead and throws them down and forward in a heavy "
                      f"double-palm strike at waist height, holding the pose for a moment, {PLANT}."),
    "Gen_TiZ": (2.0, f"{F}, swings the right arm far back behind the body, then lashes it forward and across from "
                     "right to left like cracking a long heavy rope, holding the arm stretched out across the body "
                     f"for a moment, {PLANT}."),
    "Gen_TiX": (2.0, f"{F}, circles both hands round a ball in front of the belly, then throws the right open palm "
                     f"straight forward at chest height with the left hand pulled back to the hip, {HOLD}."),
    "Gen_TiC": (2.0, f"{F}, reaches both arms far forward with open hands, then pulls both hands hard back to the "
                     "hips while sinking low as if hauling a heavy rope, holding the low pose for a moment, "
                     f"{PLANT}."),
    "Gen_TiV": (3.4, f"{F}, sinks low with both arms hanging down, slowly lifts both arms from the ground up to high "
                     "overhead as if lifting a great weight, then throws both arms forward and down in a huge push "
                     f"and holds both arms stretched forward, {PLANT}."),
    "Gen_TiF": (1.6, "A person facing forward hops up and lands in a low sideways surfing stance with the knees deep "
                     "and both arms out wide for balance, holding the stance."),
    # ------------------------------------------------------------------ Stone: rooted, heavy, low
    "Gen_StM1": (1.3, f"{F} in a low wide stance and throws a single heavy right straight punch straight ahead at "
                      f"chest height, {HOLD}."),
    "Gen_StM2": (1.3, f"{F} in a low wide stance and throws a single heavy left hook across the front at chest "
                      f"height, holding the fist out for a moment, {PLANT}."),
    "Gen_StM3": (1.5, f"{F} in a low wide stance, lifts the right fist high above the head and smashes it straight "
                      f"down like a hammer to waist height, holding the low pose for a moment, {PLANT}."),
    "Gen_StM4": (1.8, f"{F}, lifts the right knee high and stomps the right foot down hard on the ground in front, "
                      "sinking into a low wide stance with both fists clenched at the sides, holding the pose."),
    "Gen_StZ": (2.0, f"{F}, draws the right fist far back while sinking into a low wide stance, then drives a single "
                     f"huge right punch straight forward at chest height with the whole body behind it, {HOLD}."),
    "Gen_StX": (2.4, f"{F}, squats low and grips a heavy boulder on the ground in front with both hands, heaves it up "
                     "to the chest, then shoves it straight forward with both arms, holding both arms locked out "
                     f"for a moment, {PLANT}."),
    "Gen_StC": (2.0, f"{F}, lifts the right knee and stomps the right foot down hard while swinging both fists up "
                     "from the hips to in front of the face as if raising a heavy gate, holding the strong pose for "
                     "a moment."),
    "Gen_StV": (3.4, f"{F} in a wide low horse stance, slowly raises both fists high overhead with tense shaking "
                     "arms, then slams both fists down toward the ground in front while dropping into a deep crouch "
                     f"and holds the low pose, {PLANT}."),
    "Gen_StF": (1.6, "A person facing forward hops and lands in a low wide sideways stance with the knees deep, "
                     "leaning forward with the front arm pointing ahead, holding the stance."),
    # ------------------------------------------------------------------ Gust: light, circling, open hands
    "Gen_GuM1": (1.2, f"{F}, light on the feet, and throws a single quick right open-palm strike straight ahead at "
                      f"head height, {HOLD}."),
    "Gen_GuM2": (1.3, f"{F}, light on the feet, and throws a single quick left open-hand chop across the front from "
                      f"left to right at chest height, holding the arm out for a moment, {PLANT}."),
    "Gen_GuM3": (1.4, f"{F}, circles the right arm up and over and chops straight down with the open right hand to "
                      f"chest height, holding the arm out for a moment, {PLANT}."),
    "Gen_GuM4": (1.8, f"{F} and throws a single spinning right roundhouse kick at chest height, turning a full "
                      "circle and landing back in the fighting stance."),
    "Gen_GuZ": (2.0, f"{F}, draws the right open palm back beside the ear while sinking low, then thrusts the right "
                     f"open palm straight forward at chest height with the left hand held behind the back, {HOLD}."),
    "Gen_GuX": (2.0, f"{F}, circles both open hands round each other in front of the chest, then snaps both palms "
                     "forward together at chest height, holding both arms locked out at the target for a moment, "
                     f"{PLANT}."),
    "Gen_GuC": (2.0, f"{F}, sweeps both arms in a big circle around the body, then drops into a low strong guard with "
                     "both forearms crossed in front of the chest, holding the guard."),
    "Gen_GuV": (3.4, f"{F}, slowly circles both arms round and round in front of the body, bigger and bigger while "
                     "sinking low, then throws both arms forward and upward with open palms and holds both arms "
                     f"raised forward, {PLANT}."),
    "Gen_GuF": (1.6, "A person facing forward crouches low, then leaps straight up high with both arms thrown down "
                     "at the sides and the body stretched tall."),
    # ------------------------------------------------------------------ Sand: heavy, wide, pouring
    "Gen_SaZ": (2.0, f"{F}, swings the left arm far out to the left side, then lashes it across the front from left "
                     "to right like cracking a long heavy rope, holding the arm stretched out for a moment, "
                     f"{PLANT}."),
    "Gen_SaX": (2.0, f"{F}, pulls both fists back to the chest while leaning back, then throws both open hands "
                     "forward and apart with the chest pushed forward, holding both arms out wide in front for a "
                     f"moment, {PLANT}."),
    "Gen_SaC": (2.2, f"{F}, raises the right open hand high overhead, then drops to one knee and slams the right "
                     "palm flat down toward the ground in front, holding the low pose for a moment."),
    "Gen_SaV": (3.4, f"{F} in a wide low stance, slowly sweeps both arms far back behind the body with open hands, "
                     "then swings both arms forward together in a huge wide push at chest height and holds both "
                     f"arms stretched forward with a strong lean, {PLANT}."),
    "Gen_SaF": (1.6, "A person facing forward crouches low and dives forward with both arms stretched out ahead of "
                     "the head."),
}


def have(name):
    return len(glob.glob(os.path.join(HERE, "gen", name, name + "_*.npz")))


def main():
    a = sys.argv[1:]
    if not a or a[0] == "list":
        for n, (dur, prompt) in BATCHES.items():
            print(f"{n:9s} {have(n)} takes  {dur:.1f}s  {prompt[:110]}")
        return
    names = a[1:] or list(BATCHES)
    for n in names:
        dur, prompt = BATCHES[n]
        if have(n):
            print(n, "already made: skipped", flush=True)
            continue
        print("==", n, flush=True)
        r = subprocess.run([sys.executable, os.path.join(HERE, "gen.py"), "make", n, prompt, "--dur", str(dur),
                            "--n", "6", "--cfg", "3.5"], capture_output=True, text=True)
        tail = (r.stdout + r.stderr).strip().splitlines()[-8:]
        print("\n".join(tail), flush=True)
        if not have(n):
            # (never made twice by this loop: a batch that failed is reported and left for a person to look at)
            print(n, "FAILED: stopping", flush=True)
            return


if __name__ == "__main__":
    main()
