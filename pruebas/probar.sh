#!/usr/bin/env bash
# Usage: pruebas/probar.sh <caelestia-kde clone> [ref]
# Runs the installer on a throwaway HOME. ninja, cmake, readelf and systemctl are
# stubs, so nothing is compiled or restarted.
set -euo pipefail

REPO="${1:?Uso: $0 <clon de caelestia-kde> [ref]}"
REF="${2:-origin/dev}"
INSTALL="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/instalar.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP:?}"' EXIT
unset XDG_DATA_HOME XDG_CONFIG_HOME CAELESTIA_SHELL_DIR CAELESTIA_SRC CAELESTIA_LIB
export HOME="$TMP/home"

SRC="$HOME/.local/src/caelestia-kde"
SHELL_DIR="$HOME/.config/quickshell/caelestia"
LIB="$HOME/.local/lib/qt6/qml/Caelestia/lib/libcaelestia-config.so"
SO=plugin/src/Caelestia/Config/libcaelestia-config.so
mkdir -p "$SRC" "$SHELL_DIR" "$(dirname "$LIB")" "$TMP/bin"
git -C "$REPO" archive "$REF" shell | tar x -C "$SRC"
cp -a "$SRC/shell/modules" "$SRC/shell/components" "$SHELL_DIR/"
echo original > "$LIB"
mkdir -p "$SRC/shell/build/$(dirname "$SO")"
touch "$SRC/shell/build/build.ninja" "$TMP/calls"
git -C "$SRC" init -q
git -C "$SRC" add shell/plugin
git -C "$SRC" -c user.name=t -c user.email=t@example.invalid commit -qm base

# The fake build "compiles" the header into the library.
cat > "$TMP/bin/ninja" <<STUB
#!/bin/sh
echo ninja >> "$TMP/calls"
cp "$SRC/shell/plugin/src/Caelestia/Config/aiconfig.hpp" "$SRC/shell/build/$SO"
STUB
for tool in cmake readelf systemctl; do printf '#!/bin/sh\necho %s >> "%s"\n' "$tool" "$TMP/calls" > "$TMP/bin/$tool"; done
chmod +x "$TMP"/bin/*
export PATH="$TMP/bin:$PATH"

ok() { echo "ok: $1"; }
die() { echo "FALLA: $1" >&2; exit 1; }
snapshot() { (cd "$HOME" && find .config "$LIB" -type f -exec sha256sum {} + | sort -k2); }
calls() { grep -c "^$1$" "$TMP/calls" || true; }
run() { "$INSTALL" "$@" > "$TMP/out" 2>&1 || { cat "$TMP/out" >&2; die "instalar.sh $*"; }; }
original="$(snapshot)"

run desvanecido-listas
grep -q VerticalFadeListView "$SHELL_DIR/modules/sidebar/ai/HistoryPane.qml" || die "desvanecido no aplicado"
[[ ! -e "$SHELL_DIR/modules/sidebar/ai/cliagents.js" && "$(calls ninja)" == 0 ]] || die "el desvanecido tocó de más"
ok "el desvanecido se aplica solo y sin compilar"

run --quitar
run boton-nuevo-chat
grep -q clearWidth "$SHELL_DIR/modules/sidebar/ai/HistoryPane.qml" || die "botón no aplicado"
[[ "$(calls ninja)" == 0 ]] || die "el botón compiló"
ok "el botón se aplica solo y sin compilar"

run
[[ -f "$SHELL_DIR/modules/sidebar/ai/cliagents.js" && "$(calls ninja)" == 1 ]] || die "asistente no aplicado"
grep -q enableAntigravityCli "$LIB" || die "librería sin las opciones"
[[ -z "$(git -C "$SRC" status --porcelain -- shell/plugin)" ]] || die "el código fuente quedó modificado"
ok "se aplican todos y el código fuente queda limpio"

applied="$(snapshot)" restarts="$(calls systemctl)"
run
[[ "$(snapshot)" == "$applied" && "$(calls ninja)" == 1 && "$(calls systemctl)" == "$restarts" ]] || die "la segunda vez cambió algo"
ok "volver a aplicar no cambia nada"

run --quitar desvanecido-listas
grep -q clearWidth "$SHELL_DIR/modules/sidebar/ai/HistoryPane.qml" || die "quitó también el botón"
[[ -f "$SHELL_DIR/modules/sidebar/ai/cliagents.js" ]] || die "quitó también el asistente"
run --quitar
[[ "$(snapshot)" == "$original" ]] || die "no quedó como el original"
ok "al quitar queda idéntico al original"

sed -i 's/StyledListView {/OtherListView {/' "$SHELL_DIR/modules/sidebar/ai/HistoryPane.qml"
changed="$(snapshot)"
if "$INSTALL" > "$TMP/out" 2>&1; then die "aceptó un archivo que no cuadra"; fi
[[ "$(snapshot)" == "$changed" ]] || die "falló y aun así cambió algo"
ok "si un parche no cuadra no toca nada"
