FROM debian:bookworm-slim
ARG GODOT_VERSION=4.4.1-stable
ENV GODOT_VERSION=${GODOT_VERSION}
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl unzip git git-lfs make rsync python3 python3-pip \
      xvfb xauth libgl1 mesa-utils libfontconfig1 zip \
 && pip install --break-system-packages jsonschema pytest shapely pyproj \
 && curl -fsSL -o /tmp/g.zip "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip" \
 && unzip -q /tmp/g.zip -d /tmp && mv /tmp/Godot_v${GODOT_VERSION}_linux.x86_64 /usr/local/bin/godot \
 && curl -fsSL -o /tmp/t.tpz "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_export_templates.tpz" \
 && D="/root/.local/share/godot/export_templates/$(echo ${GODOT_VERSION} | sed 's/-/./')" \
 && mkdir -p "$D" && unzip -q /tmp/t.tpz 'templates/windows_release_x86_64*' 'templates/macos.zip' 'templates/version.txt' -d /tmp/tpl && rm /tmp/t.tpz && mv /tmp/tpl/templates/* "$D/" \
 && rm -rf /tmp/* /var/lib/apt/lists/* \
 && git lfs install
COPY build-loop.sh /usr/local/bin/build-loop.sh
ENTRYPOINT ["bash", "/usr/local/bin/build-loop.sh"]
