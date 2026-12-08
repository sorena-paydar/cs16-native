# Linux build of the game player: the same pinned Xash3D FWGS + CS16Client
# versions as src/setup.rs, compiled for Linux (amd64 or arm64, whichever the
# build runs on). Output is an engine-only tarball — no Valve data.
#
#   ./build.sh            # see build.sh
FROM ubuntu:22.04 AS build
ARG DEBIAN_FRONTEND=noninteractive
# Keep in sync with src/setup.rs.
ARG XASH_REPO=https://github.com/FWGS/xash3d-fwgs.git
ARG XASH_COMMIT=1414fc281b6dc986378ea7ae35086c62d782a865
ARG CLIENT_REPO=https://github.com/Velaron/cs16-client.git
ARG CLIENT_COMMIT=e30e27c3bd890f731ad7921d9c876d171aea4b32
# The SDL3 the macOS payload uses; built from source because Ubuntu 22.04 has none.
ARG SDL_VERSION=3.4.18

RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential cmake ninja-build git python3 pkg-config curl ca-certificates patchelf \
      libfontconfig-dev libfreetype-dev libpng-dev \
      libasound2-dev libpulse-dev libx11-dev libxext-dev libxrandr-dev libxcursor-dev \
      libxfixes-dev libxi-dev libxss-dev libxtst-dev libxrender-dev libxinerama-dev libwayland-dev wayland-protocols libxkbcommon-dev \
      libdrm-dev libgbm-dev libgl1-mesa-dev libgles2-mesa-dev libegl1-mesa-dev \
      libdbus-1-dev libudev-dev libdecor-0-dev \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN curl -fsSL "https://github.com/libsdl-org/SDL/releases/download/release-${SDL_VERSION}/SDL3-${SDL_VERSION}.tar.gz" | tar xz \
 && cmake -S "SDL3-${SDL_VERSION}" -B sdl-build -GNinja -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/opt/sdl3 -DSDL_STATIC=OFF -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF \
 && cmake --build sdl-build && cmake --install sdl-build

# Shallow-fetch one pinned commit with submodules (same approach as setup.rs).
RUN fetch() { \
      git init -q "$3" && cd "$3" && git remote add origin "$1" \
      && (git fetch -q --depth 1 origin "$2" || git fetch -q origin) \
      && git checkout -q "$2" \
      && git submodule update --init --recursive --depth 1 -q; \
    } \
 && fetch "$XASH_REPO" "$XASH_COMMIT" /src/xash3d-fwgs \
 && fetch "$CLIENT_REPO" "$CLIENT_COMMIT" /src/cs16-client

ENV PKG_CONFIG_PATH=/opt/sdl3/lib/pkgconfig:/opt/sdl3/lib64/pkgconfig
RUN cd /src/xash3d-fwgs \
 && ./waf configure -o build -T release $( [ "$(uname -m)" = x86_64 ] && echo -8 ) \
      -3 --sdl-use-pkgconfig --enable-bundled-deps --enable-stbtt --prefix=/ \
 && ./waf -o build build \
 && ./waf -o build install --destdir /out/CS16

RUN cd /src/cs16-client \
 && cmake -S . -B build -GNinja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/out/CS16 \
 && cmake --build build && cmake --install build

# Bundle SDL3 and every non-system shared library the game's own libraries
# need (freetype and friends), so the tarball runs on a stock desktop.
RUN cp -a /opt/sdl3/lib*/libSDL3.so* /out/CS16/ \
 && cd /out/CS16 \
 && for f in $(find . -type f \( -name '*.so' -o -perm -u+x \) ! -name '*.sh'); do \
      ldd "$f" 2>/dev/null | awk '/=>/ {print $3}'; \
    done | sort -u | grep -E 'libfreetype|libpng|libbrotli|libbz2|libz\.|libharfbuzz|libgraphite' \
    | while read -r lib; do cp -nL "$lib" /out/CS16/; done; \
    for f in /out/CS16/lib*.so*; do patchelf --set-rpath '$ORIGIN' "$f" || true; done

COPY cs16.sh /out/CS16/cs16.sh
COPY --from=cfg userconfig.cfg /out/CS16/cstrike/userconfig.cfg
ARG TARGETARCH
RUN chmod +x /out/CS16/cs16.sh \
 && tar -C /out -czf "/CS16-linux-${TARGETARCH}.tar.gz" CS16

FROM scratch AS out
COPY --from=build /CS16-linux-*.tar.gz /
