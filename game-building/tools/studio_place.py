"""Build everything in default.project.json that is not a script into this game's open Studio place, through the
Studio MCP: service properties (streaming, StarterPlayer, character destroy), plain instances
(Workspace.TestArena) and model files (src/inputs/*.model.json -> ReplicatedStorage.Inputs).
tools/studio_sync.py covers scripts and the localization table; run this first, then that.

  python3 tools/studio_place.py            (take the Studio lock first: tools/studio_lock.sh)

From Roll Up Animals' tools (first written for Steal a Ride). Needs tools/studio_mcp.py and tools/studio_sync.py beside it.

It creates or updates what the project names and never deletes anything else in the place.
Property values are typed by what Studio already holds (enum names, [x, y, z] vectors, colors), so
the project file needs no type hints.
"""
import glob
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio_mcp import Client, studio_id  # noqa: E402
from studio_sync import lua_long  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def model_node(name, model):
    """A Rojo .model.json (ClassName / Properties / Children) as a node."""
    return {
        "name": model.get("Name", name),
        "class": model["ClassName"],
        "props": model.get("Properties", {}),
        "children": [model_node(c["Name"], c) for c in model.get("Children", [])],
    }


def project_node(name, node):
    """A project tree node as a node, or None when studio_sync.py owns it (scripts, tables)."""
    path = node.get("$path")
    if path:
        full = os.path.join(ROOT, path)
        if not os.path.isdir(full):
            return None
        files = sorted(glob.glob(os.path.join(full, "*")))
        if not files or not all(f.endswith(".model.json") for f in files):
            return None  # a code folder
        children = []
        for f in files:
            stem = os.path.basename(f)[: -len(".model.json")]
            children.append(model_node(stem, json.load(open(f))))
        return {"name": name, "class": "Folder", "props": {}, "children": children}
    children = [n for n in (project_node(k, v) for k, v in node.items() if not k.startswith("$")) if n]
    return {"name": name, "class": node.get("$className", "Folder"), "props": node.get("$properties", {}),
            "children": children}


def services():
    tree = json.load(open(os.path.join(ROOT, "default.project.json")))["tree"]
    out = []
    for name, node in tree.items():
        if name.startswith("$"):
            continue
        children = [n for n in (project_node(k, v) for k, v in node.items() if not k.startswith("$")) if n]
        props = node.get("$properties", {})
        if props or children:
            out.append({"service": node.get("$className", name), "props": props, "children": children})
    return out


APPLY = """
local HttpService = game:GetService("HttpService")
local spec = HttpService:JSONDecode(%s)
local log = {}
local created, updated = 0, 0

local function convert(current, value)
  local t = typeof(current)
  if t == "EnumItem" then
    return current.EnumType[value]
  elseif t == "Vector3" then
    return Vector3.new(value[1], value[2], value[3])
  elseif t == "Color3" then
    return Color3.new(value[1], value[2], value[3])
  elseif t == "Vector2" then
    return Vector2.new(value[1], value[2])
  end
  return value
end

local function setProps(inst, props)
  for name, value in props do
    local ok, current = pcall(function() return inst[name] end)
    if not ok then
      table.insert(log, "no property " .. inst:GetFullName() .. "." .. name)
      continue
    end
    local set, err = pcall(function() inst[name] = convert(current, value) end)
    if not set then
      table.insert(log, "skipped " .. inst:GetFullName() .. "." .. name .. ": " .. tostring(err))
    end
  end
end

local function apply(parent, node)
  local inst = parent:FindFirstChild(node.name)
  if inst and inst.ClassName ~= node.class then
    table.insert(log, "replaced " .. inst:GetFullName() .. " (" .. inst.ClassName .. ")")
    inst:Destroy()
    inst = nil
  end
  if inst then
    updated += 1
  else
    inst = Instance.new(node.class)
    inst.Name = node.name
    created += 1
  end
  setProps(inst, node.props)
  for _, child in node.children do
    apply(inst, child)
  end
  if inst.Parent ~= parent then
    inst.Parent = parent
  end
end

for _, s in spec do
  local service = game:GetService(s.service)
  setProps(service, s.props)
  for _, child in s.children do
    apply(service, child)
  end
end
return string.format("created %%d, updated %%d\\n%%s", created, updated, table.concat(log, "\\n"))
"""


def main():
    spec = services()
    code = APPLY % lua_long(json.dumps(spec))
    c = Client()
    out = c.call("execute_luau", {"code": code, "datamodel_type": "Edit", "studio_id": studio_id(c)})
    c.p.terminate()
    print(out)
    if out.startswith("ERROR"):
        sys.exit(1)


if __name__ == "__main__":
    main()
