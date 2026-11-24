#!/bin/sh
# Aucun PNJ ne traverse un mur, dans toutes les missions bonus qui animent des PNJ (m10 à m30 sauf m17). GODOT = exécutable Godot.
GODOT=${GODOT:-godot}
rc=0
for k in m10 m11 m12 m13 m14 m15 m16 m18 m19 m20 m21 m22 m23 m24 m25 m26 m27 m28 m29 m30; do
  out=$($GODOT --headless --fixed-fps 60 --path game -s ../qa/integration/npc_walls_audit.gd -- --mission=$k --no-companions 2>&1)
  echo "$out" | grep "ÉCHEC\|SCRIPT ERROR\|^--- npc_walls\|collés" | cut -c1-200
  echo "$out" | grep -q -- "--- npc_walls $k : OK" || rc=1
done
exit $rc
