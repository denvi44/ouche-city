#!/bin/sh
# Joue toutes les missions bonus pilotées par les données (m10 à m30 sauf m17, m21, m22 et m23, qui ont leur propre test) avec le joueur testeur logique. GODOT = exécutable Godot.
GODOT=${GODOT:-godot}
rc=0
for k in m10 m11 m12 m13 m14 m15 m16 m18 m19 m20 m24 m25 m26 m27 m28 m29 m30; do
  out=$($GODOT --headless --fixed-fps 60 --path game -s ../qa/integration/bonus_flow.gd -- --mission=$k --no-companions 2>&1)
  echo "$out" | grep "ÉCHEC\|SCRIPT ERROR\|^--- bonus\|étape :" | cut -c1-200
  echo "$out" | grep -q -- "--- bonus $k : OK" || rc=1
done
exit $rc
