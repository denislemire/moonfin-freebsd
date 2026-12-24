#!/bin/sh
# Fetch only the prebuilt runtime. Do not include it in the Moonfin artifacts.
set -eu
expected=308f7bd0ed3cc448ca3a84331a0428e8ff145a56f38e7f515bae655c27d90f76
file=electron45-45.8.1_1.pkg
base=https://packages.ehws.generic.business/FreeBSD:16:amd64/latest/builds
dir=$(mktemp -d /tmp/moonfin-electron.XXXXXXXX)
trap 'rm -rf "$dir"' EXIT
curl --proto '=https' -fsSL --retry 3 "$base/$expected/$file" -o "$dir/$file"
test "$(sha256 -q "$dir/$file")" = "$expected"
test "$(pkg query -F "$dir/$file" '%q %n-%v')" = 'FreeBSD:16:amd64 electron45-45.8.1_1'
sudo -n pkg install -Uy "$dir/$file"
test "$(pkg query '%v' electron45)" = '45.8.1_1'
