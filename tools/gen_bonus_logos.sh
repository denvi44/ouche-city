#!/bin/sh
# Logos des missions bonus (titre + sous-titre néon) d'après tools/bonus_missions.json. Usage : PY=python3 sh tools/gen_bonus_logos.sh (PIL, numpy, scipy requis)
PY=${PY:-python3}
$PY - <<'P'
import json, subprocess, os
for m in json.load(open('tools/bonus_missions.json')):
    subprocess.run([os.environ.get('PY', 'python3'), 'tools/make_logo.py', m['title'].upper(), m['sub'], '/System/Library/Fonts/Supplemental/Brush Script.ttf|0', 'game/assets/ui/missions/%s_titre.png' % m['key']], check=True)
P
