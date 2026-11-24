#!/bin/sh
# Les personnages marchent le visage devant (joueur, compagnons, oies, PNJ des missions bonus). GODOT = exécutable Godot.
GODOT=${GODOT:-godot}
rc=0
for k in m01 m08 m10 m12 m22 m29 m30; do
  out=$($GODOT --headless --fixed-fps 60 --path game -s ../qa/integration/facing_audit.gd -- --mission=$k --sec=60 2>&1)
  echo "$out" | grep "ÉCHEC\|SCRIPT ERROR\|^--- facing" | cut -c1-200
  echo "$out" | grep -q -- "--- facing $k : OK" || rc=1
done
exit $rc
