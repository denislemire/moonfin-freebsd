#!/bin/sh
set -eu
ulimit -c 0
h=$(mktemp -d /tmp/moonfin-test.XXXXXXXX)
Xvfb -displayfd 3 -screen 0 1400x900x24 -nolisten tcp -noreset 3>"$h/display" >"$h/x.log" 2>&1 &
x=$!
cleanup() {
    kill "$x" 2>/dev/null || true
    rm -rf "$h"
}
trap cleanup EXIT
for i in $(jot 50); do
    [ -s "$h/display" ] && break
    sleep .1
done
[ -s "$h/display" ] || { cat "$h/x.log"; exit 1; }
export DISPLAY=":$(cat "$h/display")"
launcher=$(realpath "$1")
prefix=$(dirname "$(dirname "$launcher")")
desktop-file-validate "$prefix/share/applications/moonfin.desktop"
grep -qx "Icon=moonfin" "$prefix/share/applications/moonfin.desktop"
grep -q "<svg" "$prefix/share/icons/hicolor/scalable/apps/moonfin.svg"
if ! env -i HOME="$h" XDG_RUNTIME_DIR="$h" DISPLAY="$DISPLAY" TMPDIR="$h" \
    PATH=/bin:/usr/bin:/usr/local/bin DBUS_SESSION_BUS_ADDRESS=disabled: \
    MOONFIN_SMOKE=1 timeout -k 3 90 "$launcher" >"$h/log" 2>&1 ||
    ! grep -F 'PASS Moonfin Add Server' "$h/log"; then
    tail -50 "$h/log"
    exit 1
fi
