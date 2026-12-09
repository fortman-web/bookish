#!/usr/bin/env python3
"""Bundle pure Luau modules into one file the standalone `luau` CLI can run.

Roblox modules use `require(script.Parent.X)`. The CLI has no `script` and no
Instances, so this builds a tiny fake tree of module objects, wraps each
source in a function that receives its own `script`, and adds minimal
Color3 / Vector3 stand-ins. Only for pure modules (no services).

usage: bundle.py <entry.luau> <out.luau> <name=path> [<name=path> ...]
  name is a dotted path in the fake tree, e.g. Game.Config.Balance
  a folder module (init.luau) is given as Game.Config=src/shared/Config/init.luau
"""
import sys

PRELUDE = r'''
local __V3 = {}
__V3.__index = __V3
__V3.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
__V3.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
Vector3 = { new = function(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, __V3) end }
Color3 = {
  fromRGB = function(r, g, b) return { R = r / 255, G = g / 255, B = b / 255 } end,
  new = function(r, g, b) return { R = r, G = g, B = b } end,
}
Random = { new = function(seed)
  math.randomseed(seed or os.time())
  return {
    NextNumber = function(_, a, b) local r = math.random(); if a then return a + (b - a) * r end return r end,
    NextInteger = function(_, a, b) return math.random(a, b) end,
  }
end }
local __nodes = {}
local function __node(path)
  local n = __nodes[path]
  if n then return n end
  n = { __path = path }
  __nodes[path] = n
  local parent = string.match(path, "^(.*)%.[^%.]+$")
  local name = string.match(path, "([^%.]+)$")
  if parent then
    local p = __node(parent)
    n.Parent = p
    p[name] = n
  end
  n.Name = name
  return n
end
local __cache = {}
local __realRequire = require
require = function(m)
  if type(m) == "table" and m.__load then
    if __cache[m] == nil then __cache[m] = m.__load() end
    return __cache[m]
  end
  return __realRequire(m)
end
'''


def main() -> None:
    entry, out, *mods = sys.argv[1:]
    parts = [PRELUDE]
    for spec in mods:
        name, path = spec.split("=", 1)
        with open(path, encoding="utf-8") as f:
            src = f.read().replace("export type ", "type ")
        parts.append(
            f'do local script = __node("{name}")\n'
            f'script.__load = function()\n{src}\nend end\n'
        )
    with open(entry, encoding="utf-8") as f:
        parts.append("do\n" + f.read() + "\nend\n")
    with open(out, "w", encoding="utf-8") as f:
        f.write("\n".join(parts))


if __name__ == "__main__":
    main()
