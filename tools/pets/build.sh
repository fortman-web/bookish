#!/usr/bin/env bash
# Build pets: ./build.sh [Name ...]   -> out/<Name>/sheet.png, <Name>Data.luau, <Name>Clips.luau
cd "$(dirname "$0")"
BL="/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"
names=("$@"); [ ${#names[@]} -eq 0 ] && names=($(ls defs/*.py | xargs -n1 basename | sed 's/\.py$//'))
for n in "${names[@]}"; do
  "$BL" -b --factory-startup --python lib/studlib.py -- "$(pwd -W)/defs/$n.py" all "$(pwd -W)/out/$n" 2>&1 | grep -E "STUD_RESULT|Traceback|Error|line [0-9]+" | head -8
  py lib/post.py "out/$n" | tail -1
done
