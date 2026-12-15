# Skill copy: Draws one concept picture for a Meshy animal with the Codex CLI, from art/animals/concepts/<id>.brief.txt.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: python3 tools/codex_concept.py <id>   (Codex CLI logged in with `codex login`)
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""One concept picture for a Meshy giant, drawn by Codex (2D pictures are Codex's job: manual/12-pictures-with-codex.md).
Copied from Unbox An Animal's tools/codex_concepts.py (2026-12-11, build step 5b) and cut down to one animal a job.

  python3 tools/codex_concept.py <id>      draws art/animals/concepts/<id>.png from art/animals/concepts/<id>.brief.txt

The picture is the single reference Meshy makes the model from. One Codex job draws exactly one image (no redraw
inside the job); a picture that came back wrong may be asked for once more (two jobs at most: manual/12-pictures-with-codex.md). Every
raw is kept: an earlier picture is moved to <id>.try1.png before the second job. Unbox's approved Sunflower Lion concept
is attached as the style to match (art/animals/concepts/style_ref_lion.jpg, a copy). Logs: concepts/log/.
Codex never draws a word or a digit."""
import os
import shutil
import subprocess
import sys
import time

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "art", "animals", "concepts")
LOG = os.path.join(OUT, "log")
STYLE = os.path.join(OUT, "style_ref_lion.jpg")   # (skill copy) Unbox An Animal's approved lion concept, the style to match

RULES = """You are making concept art for an original Roblox game. The picture below is the SINGLE reference picture a
3D model will be generated from (image to 3D), so it must show one whole creature, clearly, and nothing else.

The style: match the attached picture exactly (it is a style reference only; draw the new creature, not a lion).
- A low-poly, faceted 3D toy: big flat planes meeting at hard edges, like a carved figure. Not smooth, not furry,
  not realistic, not a drawing.
- Few colors (three or four main ones), matte, saturated, sunny. One bold painted marking that reads from far away.
- A friendly, characterful face with two big simple bright eyes on the open front of the head, nothing overhanging
  them. Cheeky, storybook, never scary.
- One creature, whole body in frame with a generous margin, three-quarter front view, standing on a plain light-grey
  seamless studio backdrop with a soft contact shadow. Nothing else in the picture.
- Legs apart and clear of the body with grey gaps between them, feet fully visible; wings and tail readable and clear
  of the body outline.
- No text, letters, numbers, logos, borders, watermarks, props on the ground, scenery, particles, light rays or haze.

Original work only: our own invention. Nothing from any film, show, game, cereal box, mascot, toy line or brand, and
nothing that could be mistaken for one.

What to deliver: generate exactly ONE image with your image generation tool (landscape, about 1536 x 1024). Do not
generate a second one. Save it as `{id}.png` in this folder and the exact prompt you used as `{id}.prompt.txt`. Make
no other files and edit nothing outside this folder.

The creature:
"""


def main():
    pid = sys.argv[1]
    brief = open(os.path.join(OUT, pid + ".brief.txt")).read().strip()
    os.makedirs(LOG, exist_ok=True)
    png = os.path.join(OUT, pid + ".png")
    if os.path.exists(png):
        if os.path.exists(os.path.join(OUT, pid + ".try1.png")):
            raise SystemExit("two tries already made for %s (two at most: manual/12-pictures-with-codex.md)" % pid)
        shutil.move(png, os.path.join(OUT, pid + ".try1.png"))
        if os.path.exists(os.path.join(OUT, pid + ".prompt.txt")):
            shutil.move(os.path.join(OUT, pid + ".prompt.txt"), os.path.join(OUT, pid + ".try1.prompt.txt"))
    prompt = RULES.replace("{id}", pid) + brief + "\n"
    tag = "%s_%s" % (pid, time.strftime("%H%M%S"))
    cmd = ["codex", "exec", "--skip-git-repo-check", "--sandbox", "workspace-write", "-C", OUT,
           "-c", 'plugins."computer-use@openai-bundled".enabled=false',
           "-c", 'plugins."unified-computer-use@openai-bundled".enabled=false',
           "-c", 'plugins."browser@openai-bundled".enabled=false',
           "-o", os.path.join(LOG, "codex_%s_last.txt" % tag), "-i", STYLE]
    t0 = time.time()
    with open(os.path.join(LOG, "codex_%s.log" % tag), "w") as log:
        try:
            subprocess.run(cmd, input=prompt, text=True, stdout=log, stderr=subprocess.STDOUT, timeout=3000)
        except subprocess.TimeoutExpired:
            print("codex timed out: look in the folder for its picture before anything else (never sent again)")
    print("done in %.0f s:" % (time.time() - t0), "made" if os.path.exists(png) else "NOTHING DELIVERED", png)


if __name__ == "__main__":
    main()
