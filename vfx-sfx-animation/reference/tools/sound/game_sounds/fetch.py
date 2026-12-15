"""Download finished ElevenLabs generations (signed links) into raw/ or raw_music/.

    python3 fetch.py raw name=url name=url ...     (a file that is already here is left alone)
"""
import os, sys, urllib.request

here = os.path.dirname(os.path.abspath(__file__))


def main():
    folder = sys.argv[1]
    os.makedirs(os.path.join(here, folder), exist_ok=True)
    for pair in sys.argv[2:]:
        name, url = pair.split("=", 1)
        out = os.path.join(here, folder, name + ".mp3")
        if os.path.exists(out) and os.path.getsize(out) > 500:
            print("have", name)
            continue
        with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "curl/8"}), timeout=60) as r:
            data = r.read()
        with open(out, "wb") as f:
            f.write(data)
        print(name, len(data))


main()
