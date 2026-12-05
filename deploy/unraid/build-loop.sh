#!/usr/bin/env bash
# Surveille BRANCH sur GIT_URL ; à chaque nouveau commit : make test, export Windows + macOS, publication dans /out/<sha>/.
# Les packs d'assets sous licence « pas de redistribution » (EmacEArt : décor de marais, haies, herbes, rochers) ne sont PAS dans le dépôt du jeu : ils vivent dans le dépôt Gitea
# privé `ouche-city-packs` (même compte), cloné à côté (/work/ouche-city-packs) puis copié dans game/assets/packs_privees par `make packs` avant les tests et l'export.
# Sans eux le build « marche » mais n'a pas ces décors : le fichier PACKS du build le dit (present / absent) et build.log contient un AVERTISSEMENT.
# PACKS_GIT_URL peut être donné explicitement ; sinon il se déduit de GIT_URL.
#
# Fichiers publiés par build : build.log, STATUS (ok / echec), PACKS (present / absent), FrouchCity-windows.zip, FrouchCity-mac.zip.
# Liens : latest = dernier build réussi ; last = dernier build, réussi ou non. Seuls les KEEP_BUILDS derniers builds sont gardés (défaut 10).
# Mise à jour : après chaque build, si deploy/unraid/build-loop.sh a changé dans le dépôt, la boucle se relance avec la nouvelle version
# (plus besoin de reconstruire l'image pour une modification de ce script ; le Dockerfile, lui, demande toujours un `docker compose up -d --build`).
set -u
: "${GIT_URL:?}" ; BRANCH="${BRANCH:-main}" ; POLL="${POLL_SECONDS:-300}" ; KEEP="${KEEP_BUILDS:-10}" ; SRC=/work/src ; OUT=/out
PACKS_GIT_URL="${PACKS_GIT_URL:-${GIT_URL%ouche-city.git}ouche-city-packs.git}" ; PACKS=/work/ouche-city-packs
SELF="$(readlink -f "$0")"
mkdir -p /work "$OUT"
[ -d "$SRC/.git" ] || git clone "$GIT_URL" "$SRC"
cd "$SRC"

# Contrôles de l'export (remplacent les étapes « démarrage à vide » de l'ancienne CI GitHub).
check_exports() {
  echo "== contrôle des exports"
  [ -f build/windows/FrouchCity.exe ] || { echo "ÉCHEC : FrouchCity.exe absent"; return 1; }
  # Le .pck est intégré à l'exe (embed_pck=true) : un exe de moins de 20 Mo veut dire qu'il manque les données du jeu.
  [ "$(stat -c%s build/windows/FrouchCity.exe)" -gt 20000000 ] || { echo "ÉCHEC : FrouchCity.exe trop petit (données du jeu absentes ?)"; return 1; }
  [ -f build/macos/FrouchCity.zip ] || { echo "ÉCHEC : FrouchCity.zip (macOS) absent"; return 1; }
  local liste; liste="$(unzip -Z1 build/macos/FrouchCity.zip)" || { echo "ÉCHEC : zip macOS illisible"; return 1; }
  echo "$liste" | grep -q '\.app/Contents/MacOS/' || { echo "ÉCHEC : pas d'exécutable dans le .app"; return 1; }
  echo "$liste" | grep -q '\.app/Contents/Resources/.*\.pck$' || { echo "ÉCHEC : pas de .pck dans le .app"; return 1; }
  if echo "$liste" | grep -q '\.app/Contents/_CodeSignature/CodeResources$'; then echo "macOS : signature ad hoc présente"; else echo "AVERTISSEMENT : build macOS non signé (ni ad hoc)"; fi
  echo "== démarrage à vide (solo, 5 s)"
  timeout 120 xvfb-run -a godot --headless --path game -- --solo --quit-after=5 > /tmp/demarrage.log 2>&1 ; cat /tmp/demarrage.log
  grep -q "mode=SOLO" /tmp/demarrage.log || { echo "ÉCHEC : le jeu ne démarre pas en solo"; return 1; }
  if grep -qE "SCRIPT ERROR|Parse Error" /tmp/demarrage.log; then echo "ÉCHEC : erreur de script au démarrage"; return 1; fi
  echo "== exports OK"
}

# Ne garde que les KEEP derniers builds (par date), sans jamais toucher à la cible de latest.
menage() {
  local garde; garde="$(readlink "$OUT/latest" 2>/dev/null || true)"
  ls -1dt "$OUT"/*/ 2>/dev/null | sed 's:/$::' | grep -E '/[0-9a-f]{40}$' | tail -n +"$((KEEP + 1))" | while read -r vieux; do
    [ "$(basename "$vieux")" = "$garde" ] && continue
    echo "ménage : $(basename "$vieux")" ; rm -rf "$vieux"
  done
}

while true; do
  git fetch -q origin "$BRANCH" && NEW=$(git rev-parse "origin/$BRANCH") || { sleep "$POLL"; continue; }
  if [ ! -d "$OUT/$NEW" ]; then
    echo "== build $NEW"
    git checkout -q -f "$NEW" && { git lfs pull || true; } && git clean -fdq
    D="$OUT/$NEW.tmp"; rm -rf "$D"; mkdir -p "$D" build/windows build/macos
    {
      echo "== packs privés"
      if [ -d "$PACKS/.git" ]; then git -C "$PACKS" pull -q || echo "packs : pull impossible, on garde la copie locale"; else git clone -q "$PACKS_GIT_URL" "$PACKS" || echo "packs : clonage impossible"; fi
      make packs
      if [ -n "$(ls -A game/assets/packs_privees 2>/dev/null)" ]; then echo present > "$D/PACKS"; echo "packs : présents"
      else echo absent > "$D/PACKS"; echo "AVERTISSEMENT : packs privés absents, build sans leurs décors (vérifier PACKS_GIT_URL et les droits du jeton sur ouche-city-packs)"; fi
      xvfb-run -a make test NET=0 && \
      { godot --headless --path game --import || true; } && \
      godot --headless --path game --export-release "Windows Desktop" && \
      godot --headless --path game --export-release "macOS" && \
      check_exports && touch "$D/.exports_ok"
    } > "$D/build.log" 2>&1
    if [ -f "$D/.exports_ok" ]; then
      (cd build/windows && zip -qr "$D/FrouchCity-windows.zip" .)
      cp build/macos/FrouchCity.zip "$D/FrouchCity-mac.zip"
      echo ok > "$D/STATUS"
    else
      echo echec > "$D/STATUS"
    fi
    rm -f "$D/.exports_ok"; rm -rf build; mv "$D" "$OUT/$NEW"
    ln -sfn "$NEW" "$OUT/last"
    [ "$(cat "$OUT/$NEW/STATUS")" = ok ] && ln -sfn "$NEW" "$OUT/latest"
    menage
    # Nouvelle version de ce script dans le dépôt : on se relance avec (copie puis mv = nouvel inode, le script en cours n'est pas modifié sous bash).
    NEUF="$SRC/deploy/unraid/build-loop.sh"
    if [ -f "$NEUF" ] && ! cmp -s "$NEUF" "$SELF"; then
      echo "== nouvelle version de build-loop.sh : relance"
      cp "$NEUF" /work/build-loop.sh.new && mv /work/build-loop.sh.new /work/build-loop.sh && exec bash /work/build-loop.sh
    fi
  fi
  sleep "$POLL"
done
