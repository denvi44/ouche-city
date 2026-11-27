#!/usr/bin/env bash
# Surveille BRANCH sur GIT_URL ; à chaque nouveau commit : make test, export Windows + macOS, publication dans /out/<sha>/.
# Les packs d'assets sous licence « pas de redistribution » (EmacEArt : décor de marais, haies, herbes, rochers) ne sont PAS dans le dépôt du jeu : ils vivent dans le dépôt Gitea
# privé `ouche-city-packs` (même compte), cloné à côté (/work/ouche-city-packs) puis copié dans game/assets/packs_privees par `make packs` avant les tests et l'export.
# Sans eux le build « marche » mais n'a pas ces décors (c'était le cas jusqu'ici). PACKS_GIT_URL peut être donné explicitement ; sinon il se déduit de GIT_URL.
set -u
: "${GIT_URL:?}" ; BRANCH="${BRANCH:-main}" ; POLL="${POLL_SECONDS:-300}" ; SRC=/work/src ; OUT=/out
PACKS_GIT_URL="${PACKS_GIT_URL:-${GIT_URL%ouche-city.git}ouche-city-packs.git}" ; PACKS=/work/ouche-city-packs
mkdir -p /work "$OUT"
[ -d "$SRC/.git" ] || git clone "$GIT_URL" "$SRC"
cd "$SRC"
while true; do
  git fetch -q origin "$BRANCH" && NEW=$(git rev-parse "origin/$BRANCH") || { sleep "$POLL"; continue; }
  if [ ! -d "$OUT/$NEW" ]; then
    echo "== build $NEW"
    git checkout -q -f "$NEW" && { git lfs pull || true; } && git clean -fdq
    D="$OUT/$NEW.tmp"; rm -rf "$D"; mkdir -p "$D" build/windows build/macos
    {
      if [ -d "$PACKS/.git" ]; then git -C "$PACKS" pull -q || echo "packs : pull impossible, on garde la copie locale"; else git clone "$PACKS_GIT_URL" "$PACKS" || echo "packs : clonage impossible (build sans les packs privés)"; fi
      make packs ; \
      xvfb-run -a make test && \
      { godot --headless --path game --import || true; } && \
      godot --headless --path game --export-release "Windows Desktop" && \
      godot --headless --path game --export-release "macOS"
    } > "$D/build.log" 2>&1
    if [ -f build/windows/FrouchCity.exe ] && [ -f build/macos/FrouchCity.zip ]; then
      (cd build/windows && zip -qr "$D/FrouchCity-windows.zip" .)
      cp build/macos/FrouchCity.zip "$D/FrouchCity-mac.zip"
      echo ok > "$D/STATUS"
    else
      echo echec > "$D/STATUS"
    fi
    rm -rf build; mv "$D" "$OUT/$NEW"; ln -sfn "$NEW" "$OUT/latest"
  fi
  sleep "$POLL"
done
