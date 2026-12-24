#!/bin/sh
set -eu
files=$(dirname "$0")
tree=$1/tree
app=$tree/libexec/moonfin
icons=$tree/share/icons/hicolor/scalable/apps
mkdir -p "$tree/bin" "$app/web" "$tree/share/applications" "$icons"
tar -xf "$2" -C "$app/web"
test -z "$(find "$app/web" -type l)"
sed -i '' 's|<base href="/Moonfin/Web/">|<base href="/">|' "$app/web/index.html"
sed -i '' 's/"pluginMode": true/"pluginMode": false/' "$app/web/config.json"
sed -i '' '/serviceWorkerSettings: window.moonfinThemePreview/,/^  },/d' "$app/web/flutter_bootstrap.js"
cp "$files/main.cjs" "$files/LICENSE" "$app/"
cp "$files/moonfin.desktop" "$tree/share/applications/"
cp "$app/web/assets/assets/icons/moonfin_logo.svg" "$icons/moonfin.svg"
cat > "$tree/bin/moonfin" <<LAUNCH
#!/bin/sh
prefix=\$(dirname "\$(dirname "\$(realpath "\$0")")")
if [ -n "\${DISPLAY:-}" ]; then set -- --ozone-platform=x11; else set --; fi
if [ "\${MOONFIN_SMOKE:-}" = 1 ]; then set -- "\$@" --lang=en-US --disable-gpu --password-store=basic; fi
exec "$3/bin/$5" --class=moonfin "\$@" "\$prefix/libexec/moonfin/main.cjs"
LAUNCH
chmod 555 "$tree/bin/moonfin"
