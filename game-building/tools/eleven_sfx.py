"""ElevenLabs takes for the game's sounds and music: list what the manifest asks for, make ONE take of each, fetch
takes made through the ElevenLabs connector, and see the credits left. Shaping and uploading are art/sound/game/level.py
and upload.py (manual/19-sound-and-music.md).

From Fight for Animals' tools/eleven_sfx.py (its fetch) and Roll Up Animals' art/sound/game/fetch.py, made general.
The `make` and `music` commands call ElevenLabs' public API; the reference games made their takes through the
ElevenLabs connector in a Claude session instead (creative_generate_in_flow, one take each), so those two commands
were written for this folder and have not been run against a paid account yet: try one take first.

  python3 tools/eleven_sfx.py list [--ui]                       every take the manifest asks for: made or not, credits
  python3 tools/eleven_sfx.py make <id> [<id> ...] [--ui]       one take each, into raw/<id>.mp3
  python3 tools/eleven_sfx.py music <id>                        one song, into raw_music/<id>.mp3
  python3 tools/eleven_sfx.py fetch <id>=<signed link> ... [--ui]   save takes made through the connector
  python3 tools/eleven_sfx.py credits                           the account's credits used and left

--ui works on art/sound/ui/ (the ten interface sounds) instead of art/sound/game/.

THE KEY (for make, music, credits): the environment variable ELEVENLABS_API_KEY, else the file
~/.config/elevenlabs/api_key (mode 600). It is never printed. fetch needs no key.

CREDITS ARE THE USER'S MONEY. So, built in and not to be worked around:
- one take per sound. A sound that already has a take, or was sent once (its "sent" mark in the manifest), is
  refused; --again makes a new take, which is charged again, and only after the user asked for that sound again;
- a call that failed or timed out is never sent again by this tool: it may already have been charged. Look for the
  take in the ElevenLabs history and fetch it, or ask the user;
- ten takes or more in one command are refused unless --yes-batch <count> repeats the exact count, which you pass
  only after the user said yes to that count and its credits in chat;
- the manifest gets the "sent" mark (and the credits, if ElevenLabs reports them) before and after each call.
"""
import json
import os
import stat
import sys
import time
import urllib.error
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
API = "https://api.elevenlabs.io"
KEY_ENV = "ELEVENLABS_API_KEY"
KEY_FILE = os.path.expanduser("~/.config/elevenlabs/api_key")
BATCH_ASK = 10
# What the reference games were really charged (manual/19-sound-and-music.md): an interface click, model v3 with its
# own length, 17 a take; Roll Up Animals' 73 effects 178 credits in all (1 to 8 a take, about 1.6 a second asked for);
# its three songs 899 (about 7.5 a second). Plan at the highest per take, so the user is never surprised.
PLAN_PER_TAKE = 17
PLAN_PER_MUSIC_SECOND = 7.5


def folder(ui):
    return os.path.join(ROOT, "art", "sound", "ui" if ui else "game")


def load(ui):
    with open(os.path.join(folder(ui), "manifest.json")) as f:
        return json.load(f)


def save(ui, m):
    p = os.path.join(folder(ui), "manifest.json")
    tmp = p + ".tmp"
    with open(tmp, "w") as f:
        f.write(json.dumps(m, indent=1, ensure_ascii=False) + "\n")
    os.replace(tmp, p)


def key():
    k = os.environ.get(KEY_ENV, "").strip()
    if not k and os.path.isfile(KEY_FILE):
        if stat.S_IMODE(os.stat(KEY_FILE).st_mode) & 0o077:
            print("warning: %s can be read by other users; run: chmod 600 %s" % (KEY_FILE, KEY_FILE), file=sys.stderr)
        with open(KEY_FILE) as f:
            k = f.read().strip()
    if not k:
        raise SystemExit("No ElevenLabs key: set %s, or put it in %s (chmod 600). manual/01-setup-and-keys.md"
                         % (KEY_ENV, KEY_FILE))
    return k


def raw_of(ui, s, music=False):
    d = os.path.join(folder(ui), "raw_music" if music else "raw")
    for e in (".mp3", ".flac", ".wav"):
        p = os.path.join(d, s.get("take", s["id"]) + e)
        if os.path.exists(p):
            return p
    return None


def call(path, body, timeout):
    """One POST. Returns (bytes, headers). Never retried."""
    req = urllib.request.Request(API + path, data=json.dumps(body).encode(), method="POST")
    req.add_header("xi-api-key", key())
    req.add_header("Content-Type", "application/json")
    req.add_header("Accept", "audio/mpeg")
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read(), dict(r.headers)


def cost_of(headers):
    for h in ("character-cost", "x-character-count", "credits-used"):
        for k, v in headers.items():
            if k.lower() == h:
                try:
                    return float(v)
                except ValueError:
                    return v
    return None


def plan(ui, entries, music=False):
    if music:
        return round(sum(PLAN_PER_MUSIC_SECOND * float(s.get("duration", 30)) for s in entries))
    return PLAN_PER_TAKE * len(entries)


def cmd_list(ui):
    m = load(ui)
    todo, made, sent = [], 0, 0
    for s in m.get("sounds", []):
        if s.get("later") or s.get("from"):
            continue
        if raw_of(ui, s):
            made += 1
        elif s.get("sent"):
            sent += 1
            print("  SENT, NO FILE  %-18s (look for it in the ElevenLabs history; never send it again)" % s["id"])
        else:
            todo.append(s)
    for s in todo:
        print("  to make        %-18s %4ss  %s" % (s["id"], s.get("duration", "auto"), s.get("prompt", "(no prompt yet)")[:70]))
    songs = [s for s in m.get("music", []) if not raw_of(ui, s, True) and not s.get("sent")]
    for s in songs:
        print("  song to make   %-18s %4ss  %s" % (s["id"], s.get("duration", 30), s.get("prompt", "")[:70]))
    spent = sum(float(s.get("credits") or 0) for s in m.get("sounds", []) + m.get("music", []) if not s.get("from"))
    print("%d made, %d sent without a file, %d effects and %d songs to make." % (made, sent, len(todo), len(songs)))
    print("Planned cost of what is left: about %d credits (%d a take, %.1f a second of song). Spent so far: %g."
          % (plan(ui, todo) + plan(ui, songs, True), PLAN_PER_TAKE, PLAN_PER_MUSIC_SECOND, spent))
    if len(todo) >= BATCH_ASK:
        print("That is %d takes: tell the user the count and the credits and wait for a yes before making them." % len(todo))


def guard(args, n):
    if n >= BATCH_ASK:
        want = None
        if "--yes-batch" in args:
            want = args[args.index("--yes-batch") + 1]
        if want != str(n):
            raise SystemExit("%d takes in one go: ask the user first (the count and about %d credits), then run again"
                             " with --yes-batch %d." % (n, PLAN_PER_TAKE * n, n))


def cmd_make(ui, ids, args, music=False):
    m = load(ui)
    pool = m.get("music" if music else "sounds", [])
    by = {s["id"]: s for s in pool}
    entries = []
    for i in ids:
        s = by.get(i)
        if not s:
            raise SystemExit("%s is not in the manifest's %s: write it there first (its prompt and duration)."
                             % (i, "music" if music else "sounds"))
        if not s.get("prompt"):
            raise SystemExit("%s has no prompt in the manifest." % i)
        if s.get("from") or s.get("later"):
            raise SystemExit("%s is marked %s: it is not made here." % (i, "from" if s.get("from") else "later"))
        if (raw_of(ui, s, music) or s.get("sent")) and "--again" not in args:
            raise SystemExit("%s already has a take (or was sent once). One take per sound: --again only when the user"
                             " asked for this sound again, and change its prompt first." % i)
        entries.append(s)
    guard(args, len(entries))
    key()  # a missing key stops here, before anything is marked sent
    d = os.path.join(folder(ui), "raw_music" if music else "raw")
    os.makedirs(d, exist_ok=True)
    for s in entries:
        s["sent"] = time.strftime("%Y-%m-%d %H:%M")
        save(ui, m)  # marked before the call, so a crash can never lead to a second, unseen charge
        if music:
            body = {"prompt": s["prompt"], "music_length_ms": int(float(s.get("duration", 30)) * 1000),
                    "model_id": m.get("music_api_model", "music_v1"), "force_instrumental": True}
            path, timeout = "/v1/music?output_format=mp3_44100_128", 600
        else:
            body = {"text": s["prompt"], "model_id": m.get("model", "eleven_text_to_sound_v2"),
                    "prompt_influence": float(s.get("prompt_influence", 0.3))}
            if s.get("duration"):
                body["duration_seconds"] = max(0.5, min(30.0, float(s["duration"])))
            if s.get("loop"):
                body["loop"] = True
            path, timeout = "/v1/sound-generation?output_format=mp3_44100_128", 180
        try:
            data, headers = call(path, body, timeout)
        except urllib.error.HTTPError as e:
            detail = e.read().decode(errors="replace")[:300]
            hint = {401: " (the key was refused)", 402: " (out of credits: stop and tell the user)",
                    429: " (busy or a limit was reached)"}.get(e.code, "")
            raise SystemExit("%s: HTTP %d%s: %s\nNot sent again. If it was charged, the take is in the ElevenLabs"
                             " history." % (s["id"], e.code, hint, detail)) from None
        except Exception as e:  # noqa: BLE001 (a timeout may still have been charged)
            raise SystemExit("%s: %s\nNot sent again: it may have been made and charged. Look in the ElevenLabs"
                             " history and fetch it from there." % (s["id"], e)) from None
        out = os.path.join(d, s["id"] + ".mp3")
        with open(out, "wb") as f:
            f.write(data)
        c = cost_of(headers)
        if c is not None:
            s["credits"] = c
        save(ui, m)
        print("%-18s %7d bytes  credits %s" % (s["id"], len(data), c if c is not None else "(not reported: see credits)"))


def cmd_fetch(ui, pairs):
    m = load(ui)
    by = {s["id"]: (s, "raw") for s in m.get("sounds", [])}
    by.update({s["id"]: (s, "raw_music") for s in m.get("music", [])})
    for pair in pairs:
        sid, url = pair.split("=", 1)
        if sid not in by:
            raise SystemExit("%s is not in the manifest" % sid)
        s, sub = by[sid]
        d = os.path.join(folder(ui), sub)
        os.makedirs(d, exist_ok=True)
        out = os.path.join(d, s.get("take", sid) + ".mp3")
        if os.path.exists(out) and os.path.getsize(out) > 500:
            print("have", sid)
            continue
        req = urllib.request.Request(url, headers={"User-Agent": "curl/8"})
        with urllib.request.urlopen(req, timeout=60) as r:
            data = r.read()
        with open(out, "wb") as f:
            f.write(data)
        s.setdefault("sent", "connector")
        print(sid, len(data))
    save(ui, m)


def cmd_credits():
    req = urllib.request.Request(API + "/v1/user/subscription")
    req.add_header("xi-api-key", key())
    with urllib.request.urlopen(req, timeout=30) as r:
        sub = json.loads(r.read())
    used, limit = sub.get("character_count"), sub.get("character_limit")
    print("tier %s: %s of %s credits used this period%s" % (
        sub.get("tier"), used, limit, (", %s left" % (limit - used)) if isinstance(used, int) and isinstance(limit, int) else ""))


def main(argv):
    ui = "--ui" in argv
    args = [a for a in argv if a != "--ui"]
    words = []
    skip = False
    for i, a in enumerate(args):
        if skip:
            skip = False
            continue
        if a == "--yes-batch":
            skip = True
            continue
        if not a.startswith("--"):
            words.append(a)
    if not words:
        print(__doc__)
        sys.exit(2)
    cmd, rest = words[0], words[1:]
    if cmd == "list":
        cmd_list(ui)
    elif cmd == "make" and rest:
        cmd_make(ui, rest, args)
    elif cmd == "music" and len(rest) == 1:
        cmd_make(ui, rest, args, music=True)
    elif cmd == "fetch" and rest:
        cmd_fetch(ui, rest)
    elif cmd == "credits":
        cmd_credits()
    else:
        print(__doc__)
        sys.exit(2)


if __name__ == "__main__":
    main(sys.argv[1:])
