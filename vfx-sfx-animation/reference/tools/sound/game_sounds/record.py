"""Write ElevenLabs ids into manifest.json:  python3 art/sound/game/record.py id:node:session:generation ..."""
import json, os, sys
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "manifest.json")
m = json.load(open(p))
by = {s["id"]: s for s in m["sounds"]}
for arg in sys.argv[1:]:
    sid, node, sess, gen = arg.split(":")
    by[sid].update({"node_id": node, "session_id": sess, "generation_id": gen})
open(p, "w").write(json.dumps(m, indent=1, ensure_ascii=False) + "\n")
print(len(sys.argv) - 1, "recorded")
