#!/usr/bin/env bash
# Apply or remove the Suki patches on an installed Caelestia KDE. See README.md.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHELL_DIR="${CAELESTIA_SHELL_DIR:-$HOME/.config/quickshell/caelestia}"
SRC="${CAELESTIA_SRC:-$HOME/.local/src/caelestia-kde}"
LIB="${CAELESTIA_LIB:-$HOME/.local/lib/qt6/qml/Caelestia/lib/libcaelestia-config.so}"
STATE="${XDG_DATA_HOME:-$HOME/.local/share}/caelestia-sukiaddons"
HPP=shell/plugin/src/Caelestia/Config/aiconfig.hpp
BUILD="$SRC/shell/build"
SO=plugin/src/Caelestia/Config/libcaelestia-config.so

fail() { echo "Error: $*" >&2; exit 1; }

# The sections of patch $2 whose path matches $1.
section() { awk -v want="$1" '/^diff --git/{on=($0 ~ want)} on' "$2"; }
qml() { section ' b/shell/(modules|components)/' "$1"; }
patch_stage() { patch -s -f -F0 --no-backup-if-mismatch -d "$STAGE/shell" -p2 "$@"; }
is_applied() { qml "$1" | patch_stage -R --dry-run >/dev/null 2>&1; }
paths() { qml "$1" | sed -n 's|^diff --git a/shell/\(.*\) b/.*|\1|p'; }

# True when the installed library has every property that patch $1 adds.
lib_ready() {
    local prop
    for prop in $(section "$HPP" "$1" | sed -n 's/^+ *CONFIG_PROPERTY([^,]*, *\([A-Za-z]*\).*/\1/p'); do
        grep -q "$prop" "$LIB" || return 1
    done
}

# Leaves the library with patch $1 in $STAGE/lib.so; the source tree ends up as it was.
build_lib() {
    [[ -f "$BUILD/build.ninja" ]] || fail "no hay compilación previa en $BUILD (usa CAELESTIA_SRC)."
    [[ -z "$(git -C "$SRC" status --porcelain -- "$HPP")" ]] || fail "hay cambios en $SRC/$HPP."
    section "$HPP" "$1" | patch -s -f -F0 -d "$SRC" -p1 --dry-run >/dev/null || fail "$HPP cambió; el parche no cuadra."
    HPP_TOUCHED=1
    section "$HPP" "$1" | patch -s -f -F0 -d "$SRC" -p1
    nice -n 15 ninja -C "$BUILD" -j"${JOBS:-2}" "$SO"
    cp "$BUILD/$SO" "$STAGE/lib.so"
    # The built library looks for its siblings in the build tree; use the installed one's path.
    local rpath
    rpath="$(LC_ALL=C readelf -d "$LIB" | sed -n 's/.*(R.*PATH).*\[\(.*\)\]/\1/p')"
    printf 'file(RPATH_SET FILE [==[%s]==] NEW_RPATH [==[%s]==])\n' "$STAGE/lib.so" "$rpath" > "$STAGE/rpath.cmake"
    cmake -P "$STAGE/rpath.cmake"
}

cleanup() {
    [[ -z "${HPP_TOUCHED:-}" ]] || git -C "$SRC" checkout -q -- "$HPP"
    rm -rf "${STAGE:?}"
}

remove='' names=()
for arg in "$@"; do
    case "$arg" in
        --quitar) remove=1 ;;
        -*) fail "no conozco $arg. Uso: $0 [--quitar] [parche...]" ;;
        *) names+=("$arg") ;;
    esac
done
if [[ ${#names[@]} -eq 0 ]]; then
    for file in "$HERE"/parches/*.patch; do names+=("$(basename "$file" .patch)"); done
fi
for name in "${names[@]}"; do
    [[ -f "$HERE/parches/$name.patch" ]] || fail "no existe el parche $name."
done
[[ -d "$SHELL_DIR/modules" && -w "$SHELL_DIR/modules" ]] || fail "no encuentro Caelestia en $SHELL_DIR (usa CAELESTIA_SHELL_DIR)."

# Everything is rehearsed on a copy; the installation is only touched once all of it fits.
STAGE="$(mktemp -d)"
trap cleanup EXIT
mkdir "$STAGE/shell"
cp -a "$SHELL_DIR/modules" "$SHELL_DIR/components" "$STAGE/shell/"

changed=() to_build=() restore_lib=''
for name in "${names[@]}"; do
    new="$HERE/parches/$name.patch"
    old="$STATE/$name.patch"
    [[ -f "$old" ]] && is_applied "$old" || old="$new"
    [[ -n "$remove" ]] || lib_ready "$new" || to_build+=("$new")
    if is_applied "$old"; then
        if [[ -z "$remove" ]] && cmp -s "$old" "$new"; then echo "$name: ya estaba puesto."; continue; fi
        qml "$old" | patch_stage -R
        mapfile -t -O "${#changed[@]}" changed < <(paths "$old")
        [[ -z "$remove" || -z "$(section "$HPP" "$old")" ]] || restore_lib=1
    elif [[ -n "$remove" ]]; then
        echo "$name: no está puesto."; continue
    fi
    if [[ -n "$remove" ]]; then echo "$name: se quita."; continue; fi
    qml "$new" | patch_stage || fail "$name no cuadra con esta versión de Caelestia; no cambié nada."
    mapfile -t -O "${#changed[@]}" changed < <(paths "$new")
    echo "$name: se pone."
done

# ponytail: one patch touches the library; stack the headers here if a second one does.
[[ ${#to_build[@]} -eq 0 ]] || build_lib "${to_build[0]}"
# The saved library only goes back if the installed one is still ours.
if [[ -n "$restore_lib" ]]; then
    if [[ -f "$STATE/original.so" ]] && sha256sum -c --status "$STATE/lib.sha256"; then
        cp "$STATE/original.so" "$STAGE/lib.so"
    else
        echo "Dejo la librería de configuración como está: las opciones de más no estorban."
    fi
fi
[[ ${#changed[@]} -gt 0 || -f "$STAGE/lib.so" ]] || exit 0

backup="$STATE/respaldo-$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$backup"
for path in "${changed[@]}"; do
    [[ ! -f "$SHELL_DIR/$path" ]] || (cd "$SHELL_DIR" && cp -a --parents "$path" "$backup/")
done
if [[ -f "$STAGE/lib.so" ]]; then
    cp -a "$LIB" "$backup/"
    [[ -n "$restore_lib" ]] || cp -a "$LIB" "$STATE/original.so"
    cp "$STAGE/lib.so" "$LIB.new"
    mv "$LIB.new" "$LIB"
    sha256sum "$LIB" > "$STATE/lib.sha256"
fi
for path in "${changed[@]}"; do
    if [[ -f "$STAGE/shell/$path" ]]; then
        cp -a "$STAGE/shell/$path" "$SHELL_DIR/$path"
    else
        rm -f "${SHELL_DIR:?}/${path:?}"
    fi
done
for name in "${names[@]}"; do
    if [[ -n "$remove" ]]; then rm -f "${STATE:?}/${name:?}.patch"; else cp "$HERE/parches/$name.patch" "$STATE/"; fi
done
echo "Listo. Respaldo en $backup"
systemctl --user try-restart caelestia-shell.service || echo "Reinicia Caelestia a mano para ver los cambios."
