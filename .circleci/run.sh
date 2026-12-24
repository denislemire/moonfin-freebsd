#!/bin/sh
# Some FreeBSD machine images start jobs as root. Keep the build unprivileged.
set -eu
cd "$(dirname "$0")/.."
echo "Checkout user $(id -un) · uid $(id -u)"
if [ "$(id -u)" != 0 ]; then
    exec sh .circleci/package.sh
fi
umask 077
[ ! -e artifacts ] || { echo 'Refusing to replace artifacts/' >&2; exit 1; }
work=$(mktemp -d /tmp/moonfin-ci.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
rev=$(git rev-parse HEAD)
echo "Preparing a clean checkout of $rev for the unprivileged builder"
git archive --format=tar HEAD > "$work/source.tar"
mkdir "$work/src" "$work/home"
chown nobody "$work/src" "$work/home"
# Keep the parent directory and the archive under root ownership.
chmod 711 "$work"
(
    cd "$work/src"
    sudo -n -u nobody /usr/bin/env -i HOME="$work/home" USER=nobody LOGNAME=nobody \
        PATH=/sbin:/bin:/usr/sbin:/usr/bin:/usr/local/bin:/usr/local/sbin \
        LANG=C.UTF-8 TERM=xterm-256color MOONFIN_BUILD_REVISION="$rev" \
        /bin/sh -ec 'tar -xf -; id; exec sh .circleci/package.sh' < "$work/source.tar"
)
# Export only the agreed files. Do not follow links out of the build tree.
out=$work/src/artifacts
[ -d "$out" ] && [ ! -L "$out" ]
set -- "$out"/moonfin-*.pkg
[ "$#" = 1 ]
mkdir artifacts
for file in "$1" "$out/SHA256" "$out/build.txt"; do
    [ -f "$file" ] && [ ! -L "$file" ] || exit 1
    mv "$file" artifacts/
done
(cd artifacts && sha256sum -c SHA256)
