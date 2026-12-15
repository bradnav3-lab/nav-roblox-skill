"""Write config/*.json the way they are kept by hand: sections one key a line, anything short on one line, a blank line
between the top-level entries. Values and key order are never touched. From Roll Up Animals; works on any game's config (run it after editing
config/economy.json by hand, then python3 tools/gen_config.py).

  python3 tools/fmt_json.py config/economy.json
"""
import json
import sys

WIDTH = 118


def one(v):
    return json.dumps(v, ensure_ascii=False, separators=(", ", ": "))


def fmt(v, ind=0):
    pad = "  " * (ind + 1)
    end = "  " * ind
    if isinstance(v, dict):
        if not v:
            return "{}"
        flat = one(v)
        if ind >= 2 and len(flat) + len(pad) <= WIDTH:
            return flat
        items = [f"{pad}{json.dumps(k, ensure_ascii=False)}: {fmt(x, ind + 1)}" for k, x in v.items()]
        sep = ",\n\n" if ind == 0 else ",\n"
        return "{\n" + sep.join(items) + "\n" + end + "}"
    if isinstance(v, list):
        flat = one(v)
        if len(flat) + len(pad) <= WIDTH:
            return flat
        return "[\n" + ",\n".join(pad + fmt(x, ind + 1) for x in v) + "\n" + end + "]"
    return json.dumps(v, ensure_ascii=False)


def main():
    for path in sys.argv[1:]:
        data = json.load(open(path))
        text = fmt(data) + "\n"
        assert json.loads(text) == data
        open(path, "w").write(text)
        print(f"{path}: {text.count(chr(10))} lines")


if __name__ == "__main__":
    main()
