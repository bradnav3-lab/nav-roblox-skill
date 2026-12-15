"""The interface's sounds: download the takes that already exist and cut and level them. Never generates anything
(manifest.json is the record of the one take each sound got). From Unbox An Animal's art/sound/ui (copied unchanged
into Roll Up Animals). The ten finished <id>.mp3 files already sit beside it: run it only for a new or remade take.
Needs ffmpeg and ffprobe (brew install ffmpeg). A take made with tools/eleven_sfx.py --ui lands in raw/ already.

  python3 art/sound/ui/fetch_and_level.py [links.json]     links: {id: signed url}; they expire and are not kept

  raw/<id>.mp3   exactly what ElevenLabs returned
  <id>.mp3       cut ("first": only the first event; "whole": silence trimmed from both ends), mono, 44.1 kHz,
                 brought to the manifest's mean level with peaks held under -1.5 dB, a 5 ms fade in and a short
                 fade out so nothing clicks
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "raw")
os.makedirs(RAW, exist_ok=True)
man = json.load(open(os.path.join(HERE, "manifest.json")))
links = json.load(open(sys.argv[1])) if len(sys.argv) > 1 else {}


def dur(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
                         capture_output=True, text=True).stdout.strip()
    return float(out) if out else 0.0


def level(path):
    err = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-af", "volumedetect", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    get = lambda k: float(err.split(k + ": ")[1].split(" dB")[0]) if k + ": " in err else None
    return get("mean_volume"), get("max_volume")


for s in man["sounds"]:
    raw = os.path.join(RAW, s["id"] + ".mp3")
    if not os.path.exists(raw):
        url = links.get(s["id"])
        if not url:
            print("%-8s no file and no link" % s["id"])
            continue
        subprocess.run(["curl", "-sS", "-f", "-o", raw, url], check=True)
    out = os.path.join(HERE, s["id"] + ".mp3")
    tmp = out[:-4] + ".trim.wav"
    head = "silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.01"
    if s["cut"] == "first":
        trim = head + ",silenceremove=stop_periods=1:stop_duration=0.06:stop_threshold=-38dB"
    else:
        trim = head + ",areverse,silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.05,areverse"
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", raw, "-af", trim + ",afade=t=in:d=0.005",
                    "-ac", "1", "-ar", "44100", tmp], check=True)
    mean, peak = level(tmp)
    gain = max(-18.0, min(24.0, s["mean_db"] - mean))
    if peak is not None and peak + gain > -1.5:
        gain = -1.5 - peak
    d = dur(tmp)
    fade = min(0.08, d * 0.3)
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", tmp, "-af",
                    "volume=%.2fdB,afade=t=out:st=%.3f:d=%.3f" % (gain, max(0.0, d - fade), fade),
                    "-b:a", "160k", out], check=True)
    os.remove(tmp)
    m2, p2 = level(out)
    print("%-8s raw %.2fs -> %.2fs  mean %.1f dB  peak %.1f dB" % (s["id"], dur(raw), dur(out), m2, p2))
