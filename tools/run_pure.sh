#!/usr/bin/env bash
# Runs a pure Luau script (tests or the balance simulator) with the shared
# game modules bundled in. Needs the `luau` CLI on PATH or in $LUAU.
#   tools/run_pure.sh tests/Formula.spec.luau
#   tools/run_pure.sh tools/simulate.luau
set -euo pipefail
cd "$(dirname "$0")/.."
LUAU="${LUAU:-luau}"
OUT="$(mktemp -d)/bundle.luau"
S=src/shared
C=$S/Config
python3 tools/bundle.py "$1" "$OUT" \
  Game.Config=$C/init.luau \
  Game.Config.Worlds=$C/Worlds.luau \
  Game.Config.Characters=$C/Characters.luau \
  Game.Config.Rarities=$C/Rarities.luau \
  Game.Config.Pets=$C/Pets.luau \
  Game.Config.Titles=$C/Titles.luau \
  Game.Config.Artifacts=$C/Artifacts.luau \
  Game.Config.Balance=$C/Balance.luau \
  Game.Config.Rewards=$C/Rewards.luau \
  Game.Config.Shop=$C/Shop.luau \
  Game.Config.Codes=$C/Codes.luau \
  Game.Formula=$S/Formula.luau \
  Game.Format=$S/Format.luau \
  LihFolk.Odds=src/lib/Odds.luau
"$LUAU" "$OUT"
