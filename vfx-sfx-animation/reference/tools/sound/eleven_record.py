"""Write ElevenLabs ids into audio/eleven/manifest.json:  python3 tools/eleven_record.py name:node:session:generation ...
(name = a fighting sound's slot or a plain sound's key; then print the next lines that have no generation yet)."""
import json, os, sys
P = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio", "eleven", "manifest.json")
m = json.load(open(P))
by = {s.get("slot") or s["key"]: s for s in m["sounds"]}
for a in sys.argv[1:]:
    slot, node, sess, gen = a.split(":")
    assert "generation_id" not in by[slot], slot + " already has a take"
    by[slot].update({"node_id": node, "session_id": sess, "generation_id": gen})
json.dump(m, open(P, "w"), indent=1)
left = [s for s in m["sounds"] if "generation_id" not in s]
print(len(m["sounds"]) - len(left), "made,", len(left), "left")
for s in left[:11]:
    print(s.get("slot") or s["key"], "|", s["prompt"])
