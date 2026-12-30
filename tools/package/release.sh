#!/usr/bin/env bash
# Tras exportar ambos ejecutables de 64 bits con los presets de Godot.
set -eu
cd "$(dirname "$0")/../.."
dest="$(realpath "${1:-build}")"
mkdir -p "$dest"
for target in windows linux; do
    cp -R tools/package/{LEEME.txt,Licencias} "build/$target/"
done
chmod +x build/linux/Tumansk.x86_64
(
    cd build/windows
    "${MAKENSIS:-makensis}" -NOCD ../../tools/package/windows.nsi
    mv Tumansk-0.2.12-Instalador.exe "$dest/"
    zip -q -r "$dest/Tumansk-0.2.12-Windows.zip" Tumansk.exe LEEME.txt Licencias
)
tar -C build/linux -czf "$dest/Tumansk-0.2.12-Linux.tar.gz" Tumansk.x86_64 LEEME.txt Licencias
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage"/{DEBIAN,usr/{bin,lib/tumansk,share/{applications,icons/hicolor/scalable/apps,doc/tumansk}}}
cat > "$stage/DEBIAN/control" <<'CONTROL'
Package: tumansk
Version: 0.2.12
Architecture: amd64
Section: games
Priority: optional
Maintainer: Tumansk <tumansk@example.invalid>
Depends: libc6, libstdc++6, libvulkan1, libx11-6, libasound2 | libasound2t64
Description: Tumansk · Siete nombres
 Supervivencia y exploración en una ciudad abandonada.
CONTROL
install -m 755 build/linux/Tumansk.x86_64 "$stage/usr/lib/tumansk/"
ln -s ../lib/tumansk/Tumansk.x86_64 "$stage/usr/bin/tumansk"
cp -R tools/package/{Licencias,LEEME.txt} "$stage/usr/share/doc/tumansk/"
cp icon.svg "$stage/usr/share/icons/hicolor/scalable/apps/tumansk.svg"
cat > "$stage/usr/share/applications/tumansk.desktop" <<'ENTRY'
[Desktop Entry]
Name=Tumansk
Exec=tumansk
Icon=tumansk
Type=Application
Categories=Game;AdventureGame;
Terminal=false
ENTRY
chmod 755 "$stage" "$stage/DEBIAN"
chmod -R a+rX "$stage/usr" "$stage/DEBIAN"
dpkg-deb --root-owner-group -Zgzip -z4 --build "$stage" "$dest/Tumansk-0.2.12-amd64.deb"
