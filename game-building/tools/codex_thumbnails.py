"""Store art by the Codex CLI: thumbnails, each a different reason to click, and the game icon. FILES ONLY:
nothing here is uploaded or switched on; that is your user's call, every time.

From Roll Up Animals (its runner was cut down from Unbox An Animal's "game style" round). How to run, from the
project root:

  python3 tools/codex_thumbnails.py list
  python3 tools/codex_thumbnails.py run [--only t1_cluck_chase,icon]

Needs: the Codex CLI logged in (`codex login`), and tools/codex_ui_art.py beside this file (for its
one-Codex-job-at-a-time wait). The prompt is art/store/prompts/store_art.md. The reference pictures named in
REF_FILES go in art/store/refs/ (a missing one is skipped): your user's style references (style only, never their
content), a render of Roblox's real default avatar, and renders of your own game's things.

The ITEMS below are Roll Up Animals' five thumbnails and icon, kept as worked examples of a brief. Replace them.
One Codex job at a time (it waits for any other `codex exec`), two items a job. Raw pictures: art/store/raw/<id>.png
(kept). For a second try, move the first to raw/<id>.try1.png, then `run --only <id>`; never a third. Words and the
one true number are set by tools/store_art_pack.py, never by Codex. Logs: art/store/log/. Two jobs in a row that
deliver nothing is the usage limit: it stops with exit code 3.
"""
import os
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from codex_ui_art import wait_for_other_codex  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
STORE = os.path.join(ROOT, "art", "store")
RAW = os.path.join(STORE, "raw")
REFS = os.path.join(STORE, "refs")
LOG = os.path.join(STORE, "log")
PROMPT = os.path.join(STORE, "prompts", "store_art.md")
# style_game.png: your user's reference thumbnails (style only); player_roblox.png: Roblox's real default avatar; the rest:
# renders of your own game (the ball, the herd, the alphas, the rare ones, the shop items). Name yours here.
REF_FILES = ["style_game.png", "player_roblox.png", "game.png", "herd.png", "alphas.png", "rares.png", "balls_wheels.png"]

# EXAMPLES from Roll Up Animals. (id, brief). Five reasons to click: the chase, the growth, the lucky pop, the
# training, the rare one in a stampede.
ITEMS = [
    ("t1_cluck_chase", "THE CHASE (the picture the game's bible names: a kid running on top of a ball of animals with a giant rooster "
     "chasing). Ground: a bright green lawn of square toy studs to a straight horizon a little below the middle, a white fence "
     "and two round blocky trees far behind; plain blue sky. RIGHT OF THE MIDDLE: the ball from game.png, big (twice the "
     "player's height), white and red, packed with chunky brick chicks, piglets and sheep stuck all over it, legs and heads "
     "poking out, rolling to the right; ON TOP of it the player (face A, the smug grin) running on the ball like a log-roller, "
     "arms out. LEFT: Big Cluck (alphas.png, the first one: the blue-grey faceted rooster with the red comb and yellow ruff), "
     "enormous, three times the ball's height, running after them with his wings up and beak open, a red tilted !! over his "
     "head. A few brick chicks scattering on the grass between them. EMPTY CORNER: the top-right (the right half of the top "
     "third)."),
    ("t2_bigger_ball", "BIGGER AND BIGGER. A side-on row of four square ground blocks going UP to the right like wide stairs, "
     "each a bright green top of toy studs and a darker chequered green front face with a thin black outline. On each block one "
     "ball of animals (game.png), each clearly bigger than the last: 1 (left, lowest): a small ball with three chicks stuck on "
     "it; 2: a bigger ball of chicks and piglets; 3: a much bigger ball of piglets and sheep; 4 (right, the highest and widest): "
     "an enormous ball, as tall as the picture allows below the safe area, packed with cows and sheep, legs poking out "
     "everywhere. The player (face A) stands on top of the enormous one, one arm up. A thick yellow arc hops from ball to ball "
     "left to right. Plain blue sky. EMPTY CORNER: the top-left (the left half of the top third)."),
    ("t3_golden_pop", "THE LUCKY POP. Ground: a bright green lawn of square toy studs; plain blue sky. LEFT: the player (face A) "
     "jumping with both arms up beside the two halves of a white and red ball that has just burst open on the grass, a ring of "
     "small white puffs round it. RIGHT: what came out of it: the Cow (herd.png, the last animal) in its GOLDEN version, its "
     "whole blocky body polished bright gold with a small red-jewelled gold crown on its head, standing tall, four times the "
     "player's height. One fat red curved arrow comes down from the upper middle of the sky and points at the golden cow. "
     "EMPTY CORNER: the top-left (the left half of the top third)."),
    ("t4_wheel_train", "TRAIN, THEN ROLL BIGGER. A diagram read left to right. Ground: a bright green lawn of square toy studs "
     "to a straight horizon; plain blue sky. LEFT: the player (face D, the plain smile) running inside a chunky hamster wheel on "
     "its stand (balls_wheels.png, the red, white and blue striped wheel). A fat red arrow points right from the wheel to the "
     "RIGHT: the same player pushing an enormous ball of animals (game.png) with both hands, the ball five times his height, "
     "packed with cows and sheep. EMPTY CORNER: the top-right (the right half of the top third)."),
    ("t5_rare_stampede", "THE RARE ONE. Ground: a bright green lawn of square toy studs to a straight horizon; plain blue sky. "
     "RIGHT: a running herd of brick sheep, cows and piglets coming toward the left in a loose line, and at its head, big and "
     "in front, the Aurora Fox (rares.png, the second: indigo with a white chest and a long tail of green, cyan and violet "
     "light), three times the size of a cow. LEFT: the player (face A) on top of a big ball of animals (game.png), rolling right "
     "straight at the fox, a red tilted !! over his head. EMPTY CORNER: the top-left (the left half of the top third)."),
    ("icon", "THE GAME ICON, square 1024 x 1024. The player (face A, the smug grin) standing on top of a big round ball of "
     "animals (game.png: a white and red ball packed with chunky brick chicks, piglets, sheep and a cow, legs and heads poking "
     "out), the ball filling the lower two thirds of the square, the player's head and arms near the top, one arm up. Behind, "
     "small and peeking in from the right edge, Big Cluck's head (alphas.png, the first) looking at them. Background: one "
     "smooth blue sky gradient and a strip of bright green stud lawn at the very bottom. Big and simple enough to read at 150 "
     "pixels."),
]


def run_job(n, job):
    wait_for_other_codex()
    lines = ["- `%s`: %s" % (tid, brief) for tid, brief in job]
    prompt = open(PROMPT).read() + "\n".join(lines) + "\n"
    tag = "%s_%d" % (time.strftime("%H%M%S"), n)
    cmd = ["codex", "exec", "--skip-git-repo-check", "--sandbox", "workspace-write", "-C", STORE,
           "-c", 'plugins."computer-use@openai-bundled".enabled=false',
           "-c", 'plugins."unified-computer-use@openai-bundled".enabled=false',
           "-c", 'plugins."browser@openai-bundled".enabled=false',
           "-o", os.path.join(LOG, "codex_%s_last.txt" % tag)]
    for f in REF_FILES:
        if os.path.exists(os.path.join(REFS, f)):
            cmd += ["-i", os.path.join(REFS, f)]
    cmd += ["-"]
    t0 = time.time()
    with open(os.path.join(LOG, "codex_%s.log" % tag), "w") as log:
        try:
            subprocess.run(cmd, input=prompt, text=True, stdout=log, stderr=subprocess.STDOUT, timeout=3300)
        except subprocess.TimeoutExpired:
            log.write("\n[driver] timed out\n")
    made = [t for t, _ in job if os.path.exists(os.path.join(RAW, t + ".png"))]
    print("job %d: %d of %d drawn in %.0f s: %s" % (n, len(made), len(job), time.time() - t0, made), flush=True)
    return made


def main():
    a = sys.argv[1:]
    todo = [x for x in ITEMS if not os.path.exists(os.path.join(RAW, x[0] + ".png"))]
    if a[:1] == ["list"]:
        print("left:", [t for t, _ in todo])
        return
    if a[:1] != ["run"]:
        print(__doc__)
        sys.exit(2)
    if "--only" in a:
        only = set(a[a.index("--only") + 1].split(","))
        todo = [x for x in todo if x[0] in only]
    os.makedirs(LOG, exist_ok=True)
    os.makedirs(RAW, exist_ok=True)
    dry = 0
    for n, k in enumerate(range(0, len(todo), 2)):
        if run_job(n, todo[k:k + 2]):
            dry = 0
        else:
            dry += 1
            if dry >= 2:
                print("STOPPED: two jobs in a row delivered nothing (the Codex usage limit)")
                sys.exit(3)


if __name__ == "__main__":
    main()
