"""Codex paints each animal's mutation portraits: its finished 2D portrait repainted in the six mutation looks
(Golden, Frozen, Lava, Storm, Rainbow, Galaxy), then the same sheet with the silly faces. One job at a time, one
animal a job, until every animal has its twelve pictures or Codex's usage runs out. Never two at once: on an 8 GB
Mac two image jobs at once crashed the machine (the reference game's designer: "one at a time so my computer
doesn't crash").

From Roll Up Animals (which took it from Unbox An Animal). How to run, from the project root:

  python3 tools/codex_mutation_portraits.py list
  python3 tools/codex_mutation_portraits.py refs [<id> ...]        art/gui/refs/animals_mut/<id>/ guide, looks, silly
  python3 tools/codex_mutation_portraits.py run [--max-jobs N] [--only a,b]

Needs: the Codex CLI logged in (`codex login`), tools/codex_ui_art.py beside this file (its animal list and its
one-job-at-a-time wait), art/gui/tools/process_mut.py (cuts the sheets), and the prompt
art/gui/prompts/mutation_portraits.md. macOS only for the memory check (`memory_pressure`).

References: the finished portrait art/gui/out/animals/<id>.png and the renders of the six mutation models,
art/animals/mutations/review/<id>.png (7 tiles across: plain first, then the six looks).
Finished: art/gui/out/animals_mut/<id>_<look>[_silly].png; all twelve on one picture: art/gui/review/mut/<id>.png.
Look at each one and add its id to art/gui/review/mut/CHECKED.txt; tools/ui_art_pack.py packs only checked ones.
Logs: art/gui/review/mut/codex_<id>.log; STATUS.txt there holds every line, and a file STOP there stops the run
before its next job. Before each job it waits for free memory (15%) and disk (2 GB). Exit 3: out of usage (STATUS
says when it comes back); exit 4: two animals in a row not delivered. Run it again later: it carries on.
"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from codex_ui_art import all_animals, wait_for_other_codex  # noqa: E402

ANIMALS = all_animals()
FAIRY_IDS = set()  # ids of the sculpted, faceted Meshy animals, e.g. {"big_cluck"}: their portraits are painted that way

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GUI = os.path.join(ROOT, "art", "gui")
PETS = os.path.join(ROOT, "art", "animals")
REFS = os.path.join(GUI, "refs", "animals_mut")
OUT = os.path.join(GUI, "out", "animals_mut")
REVIEW = os.path.join(GUI, "review", "mut")
PROMPT = os.path.join(GUI, "prompts", "mutation_portraits.md")
LOOKS = ("golden", "frozen", "lava", "storm", "rainbow", "galaxy")
DONE_BEFORE = set()  # ids to skip (finished some other way)
MODEL_NAME = {}  # id -> the model folder's name, where the two differ


def review_sheet(aid):
    return os.path.join(PETS, "mutations", "review", MODEL_NAME.get(aid, aid) + ".png")


def tiles(aid):
    """The six looks' front renders, in order, or None while the model is not built."""
    p = review_sheet(aid)
    if os.path.exists(p):  # 7 tiles across (plain first), front row and back row, a strip of names on top
        im = Image.open(p).convert("RGB")
        s = im.width // 7
        top = im.height - 2 * s
        return [im.crop((k * s, top, (k + 1) * s, top + s)) for k in range(1, 7)]
    p = os.path.join(PETS, MODEL_NAME.get(aid, aid), "mutations", "sheet_3q.png")
    if os.path.exists(p):  # 4 across, 2 down, each with a strip of names on top
        im = Image.open(p).convert("RGB")
        s, strip = im.width // 4, im.height // 2 - im.width // 4
        at = [(k % 4 * s, k // 4 * (s + strip) + strip) for k in range(1, 7)]
        return [im.crop((x, y, x + s, y + s)) for x, y in at]
    return None


def make_refs(aid):
    """guide.png (the portrait six times on green), looks.png (the renders, same places), silly.png."""
    ts = tiles(aid)
    if not ts:
        return False
    d = os.path.join(REFS, aid)
    os.makedirs(d, exist_ok=True)
    por = Image.open(os.path.join(GUI, "out", "animals", aid + ".png")).convert("RGBA")
    sil = Image.open(os.path.join(GUI, "out", "animals", aid + "_silly.png")).convert("RGBA")
    por = por.crop(por.getbbox())
    # room above and beside for the crown, the crystals, the ring
    f = min(350 / por.height, 400 / por.width)
    por = por.resize((round(por.width * f), round(por.height * f)), Image.LANCZOS)
    guide = Image.new("RGB", (1536, 1024), (0, 255, 0))
    looks = Image.new("RGB", (1536, 1024), (200, 222, 200))
    for k in range(6):
        x, y = k % 3 * 512, k // 3 * 512
        guide.paste(por, (x + (512 - por.width) // 2, y + 512 - 42 - por.height), por)
        looks.paste(ts[k].resize((512, 512), Image.LANCZOS), (x, y))
    guide.save(os.path.join(d, "guide.png"))
    looks.save(os.path.join(d, "looks.png"))
    flat = Image.new("RGB", sil.size, (0, 255, 0))
    flat.paste(sil, (0, 0), sil)
    flat.save(os.path.join(d, "silly.png"))
    return True


def finished(aid):
    return all(os.path.exists(os.path.join(OUT, "%s_%s%s.png" % (aid, l, s))) for l in LOOKS for s in ("", "_silly"))


def queue(only=None):
    ids = [a for a, _, _ in ANIMALS if a not in DONE_BEFORE]
    return [a for a in ids if not finished(a) and (not only or a in only)]


def usage():
    """(5-hour percent, its reset, weekly percent, its reset) from Codex's newest session file, or None."""
    for f in sorted(glob.glob(os.path.expanduser("~/.codex/sessions/*/*/*/*.jsonl")), reverse=True)[:2]:
        last = None
        for l in open(f):
            if '"rate_limits"' in l:
                try:
                    last = json.loads(l)["payload"]["rate_limits"] or last
                except (KeyError, ValueError):
                    pass
        if last and last.get("primary"):
            p, s = last["primary"], last.get("secondary") or {}
            return p.get("used_percent"), p.get("resets_at"), s.get("used_percent"), s.get("resets_at")
    return None


def status(msg):
    os.makedirs(REVIEW, exist_ok=True)
    print(msg, flush=True)
    with open(os.path.join(REVIEW, "STATUS.txt"), "a") as f:
        f.write(time.strftime("%m-%d %H:%M:%S ") + msg + "\n")


def free_memory():
    out = subprocess.run(["memory_pressure", "-Q"], capture_output=True, text=True).stdout
    m = re.search(r"free percentage: (\d+)%", out)
    return int(m.group(1)) if m else 100


def wait_for_room():
    said = False
    while True:
        mem, disk = free_memory(), shutil.disk_usage(ROOT).free / 1e9
        if mem >= 15 and disk >= 2:
            return
        if not said:
            status("waiting: %d%% of memory free, %.1f GB of disk" % (mem, disk))
            said = True
        time.sleep(30)


def run_job(aid, silly):
    wait_for_other_codex()
    d = os.path.join(REFS, aid)
    os.makedirs(os.path.join(GUI, "raw", "animals_mut"), exist_ok=True)
    os.makedirs(REVIEW, exist_ok=True)
    kind = ("sculpted and faceted" if aid in FAIRY_IDS else "as its portrait is")
    prompt = open(PROMPT).read() + ("The animal: `%s` (%s). Silly face: %s. `guide.png`, `looks.png` and `silly.png` are in "
                                    "`refs/animals_mut/%s/`.\n" % (aid, kind, silly, aid))
    cmd = ["codex", "exec", "--skip-git-repo-check", "--sandbox", "workspace-write", "-C", GUI,
           "-c", 'plugins."computer-use@openai-bundled".enabled=false',
           "-c", 'plugins."unified-computer-use@openai-bundled".enabled=false',
           "-c", 'plugins."browser@openai-bundled".enabled=false',
           "-o", os.path.join(REVIEW, "codex_%s_last.txt" % aid)]
    for f in ("guide.png", "looks.png", "silly.png"):
        cmd += ["-i", os.path.join(d, f)]
    cmd += ["-"]
    t0 = time.time()
    log_path = os.path.join(REVIEW, "codex_%s.log" % aid)
    with open(log_path, "w") as log:
        try:
            subprocess.run(cmd, input=prompt, text=True, stdout=log, stderr=subprocess.STDOUT, timeout=2400)
        except subprocess.TimeoutExpired:
            log.write("\n[driver] timed out\n")
    txt = open(log_path, errors="replace").read()[-20000:]
    raws = [os.path.join(GUI, "raw", "animals_mut", aid + s + ".png") for s in ("", "_silly")]
    note = ""
    if all(os.path.exists(r) for r in raws):  # cut them here, whatever Codex said it did
        r = subprocess.run([sys.executable, "tools/process_mut.py"] + raws + [aid], cwd=GUI, capture_output=True, text=True)
        note = (r.stdout.strip().splitlines() or ["(no word from process_mut)"])[-1]
        if r.returncode and "Traceback" in r.stderr:
            note = r.stderr.strip().splitlines()[-1]
    u = usage()
    status("%s %s in %.0fs: %s%s" % ("DONE" if finished(aid) else "NOT DONE", aid, time.time() - t0, note or "no sheets",
                                    (" | Codex 5h %s%%, week %s%%" % (u[0], u[2])) if u else ""))
    return finished(aid), txt, u


def main():
    args = sys.argv[1:]
    if args[:1] == ["list"]:
        q = queue()
        print("%d of %d animals finished; left: %s" % (len(ANIMALS) - len(DONE_BEFORE) - len(q), len(ANIMALS) - len(DONE_BEFORE), ", ".join(q)))
        print("no renders yet:", [a for a in q if not tiles(a)])
        return
    if args[:1] == ["refs"]:
        for a in args[1:] or queue():
            print(a, "ok" if make_refs(a) else "no renders yet")
        return
    if args[:1] != ["run"]:
        print(__doc__)
        sys.exit(2)
    max_jobs = int(args[args.index("--max-jobs") + 1]) if "--max-jobs" in args else 999
    only = args[args.index("--only") + 1].split(",") if "--only" in args else None
    os.makedirs(REVIEW, exist_ok=True)
    lock = os.path.join(REVIEW, "RUNNING")
    if os.path.exists(lock):
        try:
            os.kill(int(open(lock).read()), 0)
            raise SystemExit("already running (one at a time)")
        except (ValueError, ProcessLookupError):
            pass
    open(lock, "w").write(str(os.getpid()))
    silly = {a: s for a, _, s in ANIMALS}
    tried, dry = set(), 0
    try:
        for _ in range(max_jobs):
            if os.path.exists(os.path.join(REVIEW, "STOP")):
                status("STOP file found: stopping")
                break
            q = [a for a in queue(only) if a not in tried and tiles(a)
                 and os.path.exists(os.path.join(GUI, "out", "animals", a + "_silly.png"))]
            if not q:
                status("ALL DONE: %d animals still without pictures" % len(queue()))
                break
            aid = q[0]
            tried.add(aid)
            make_refs(aid)
            wait_for_room()
            ok, log, u = run_job(aid, silly[aid])
            if re.search(r"usage limit|rate limit reached|out of credits", log, re.I) and not ok:
                when = time.strftime("%m-%d %H:%M", time.localtime(u[1])) if u and u[1] else "?"
                status("OUT OF USAGE: the 5-hour window comes back %s; %d animals left" % (when, len(queue())))
                sys.exit(3)
            dry = 0 if ok else dry + 1
            if dry >= 2:  # two jobs in a row that deliver nothing is the usage limit: stop
                status("STOPPED: two animals in a row were not delivered: see %s/codex_*.log" % REVIEW)
                sys.exit(4)
    finally:
        if os.path.exists(lock):
            os.remove(lock)


if __name__ == "__main__":
    main()
