#!/bin/sh
set -eu
umask 077
cd "$(dirname "$0")/.."
[ "$(id -u)" != 0 ] && [ "$(pkg config ABI)" = FreeBSD:16:amd64 ] || exit 1
work=$(mktemp -d /tmp/moonfin-pkg.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
port=$PWD/multimedia/moonfin
version=$(make -V DISTVERSION)
revision=$(make -V PORTREVISION)
pkgversion=$version${revision:+_$revision}
runtime=electron45
pkg info -e "$runtime" || { echo "Install electron45" >&2; exit 1; }
make fetch
archive=$PWD/.cache/$(make -v ARCHIVE)
sh "$port/files/build.sh" "$work" "$archive" /usr/local /usr/local "$runtime"
mkdir -p "$work/root/usr" "$work/meta" "$work/output" "$work/audit"
mv "$work/tree" "$work/root/usr/local"
prefix=$work/root/usr/local
find "$prefix" -type d -exec chmod 755 {} +
find "$prefix" -type f -exec chmod 644 {} +
chmod 555 "$prefix/bin/moonfin"
(cd "$prefix" && {
    printf '@owner root\n@group wheel\n'
    find bin libexec share -type f | sort
}) >"$work/plist"
cat >"$work/meta/+MANIFEST" <<JSON
{
  "name":"moonfin", "version":"$pkgversion", "origin":"multimedia/moonfin",
  "prefix":"/usr/local", "comment":"Moonfin web client for FreeBSD Electron",
  "maintainer":"denis@lemire.name", "www":"https://moonfin.io/",
  "categories":["multimedia"], "licenses":["GPLv3"],
  "deps":{
    "$runtime":{"origin":"devel/$runtime","version":"$(pkg query '%v' "$runtime")"},
    "desktop-file-utils":{"origin":"devel/desktop-file-utils","version":"$(pkg query '%v' desktop-file-utils)"}
  }
}
JSON
cp "$port/pkg-descr" "$work/meta/+DESC"
pkg create -l 6 -m "$work/meta" -p "$work/plist" -r "$work/root" -o "$work/output"
set -- "$work/output/"*.pkg
pkg info -F "$1" -d
tar -xf "$1" -C "$work/audit"
diff -qr "$prefix" "$work/audit/usr/local"
sh "$port/files/test.sh" "$work/audit/usr/local/bin/moonfin"
(
    cd "$work/output"
    sha256 *.pkg >SHA256
    cat SHA256
    {
        echo "Source ${MOONFIN_BUILD_REVISION:-local}"
        uname -srm
        pkg query '%n %v' "$runtime"
        echo 'Passed Moonfin Flutter startup tests under Xvfb'
    } >build.txt
)
mkdir -p artifacts
mv "$work/output/"* artifacts/
(cd artifacts && sha256sum -c SHA256)
