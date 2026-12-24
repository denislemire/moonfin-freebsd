# Moonfin for FreeBSD

This unofficial FreeBSD 16 amd64 package runs [Moonfin Core 3.2.0](https://github.com/Moonfin-Client/Moonfin-Core/releases/tag/3.2.0)
in system Electron. The package includes the Flutter web app, launcher, desktop
entry and icon. Electron is a separate binary dependency. Playback depends on
Chromium's codecs, your server's transcoding settings and browser access rules.
Use an HTTPS media server when available.

## Install

Use the matching Electron package listed in `artifacts/build.txt`.

```sh
(cd artifacts && sha256sum -c SHA256)
pkg info -F artifacts/moonfin-3.2.0.pkg -d
sudo pkg install -U ./artifacts/moonfin-3.2.0.pkg
moonfin
```

Select **Add Server** or launch Moonfin from the desktop menu.
The app uses an isolated profile in `~/.config/Moonfin` by default. It serves
the bundled files on 127.0.0.1 port 38479 while running. It requires a random
per-launch request header from the app. The stable address preserves browser
storage between launches. Remove with `sudo pkg delete moonfin`. The profile
remains in your home directory.

## Build and test

Install ca_root_nss, curl, desktop-file-utils, xorg-vfbserver and a supported
FreeBSD Electron package. Mount procfs at /proc. Run `make` as a normal user.
The build checks the upstream archive against distinfo, switches the web app
from Moonbase plugin mode to standalone mode, changes the base URL to the root
and skips the service worker. The packaged files are updated by pkg.

The build compares the unpacked package to staging, validates the desktop file
and uses a disposable profile under Xvfb to check for Add Server and the release
version. Run `make test` to repeat the test against an installed package.
Authentication and media playback require a separate interactive check.

With a ports tree in /usr/ports, use `make -C multimedia/moonfin stage test check-plist`.
Set ELECTRON_MAJOR to select the runtime for the port. The default is 43.

Moonfin is distributed under [GPLv3](multimedia/moonfin/files/LICENSE).
[Upstream source for this build](https://github.com/Moonfin-Client/Moonfin-Core/tree/d0eb05edd1cef0602fbb4483dc924f878547f00c).
