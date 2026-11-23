#!/usr/bin/env bash
# Surveille BRANCH sur GIT_URL ; à chaque nouveau commit : make test, export Windows + macOS, publication dans /out/<sha>/.
set -u
: "${GIT_URL:?}" ; BRANCH="${BRANCH:-main}" ; POLL="${POLL_SECONDS:-300}" ; SRC=/work/src ; OUT=/out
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
