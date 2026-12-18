#!/usr/bin/env bash
set -euo pipefail

prefix="build/artifacts/bili-music-${1:?release tag required}-linux"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/rpm" "$tmp/arch"
[[ -s $prefix-x86_64.AppImage ]]
dpkg-deb -x "$prefix-amd64.deb" "$tmp/deb"
bsdtar -xf "$prefix-x86_64.rpm" -C "$tmp/rpm"
bsdtar -xf "$prefix-x86_64.pkg.tar.zst" -C "$tmp/arch"
grep -Fxq 'pkgname = bili-music' "$tmp/arch/.PKGINFO"
version=${1#v}
version=${version/-/pre}
grep -Fxq "pkgver = ${version//-/_}-1" "$tmp/arch/.PKGINFO"
grep -Fxq 'arch = x86_64' "$tmp/arch/.PKGINFO"
grep -Fxq 'depend = mpv' "$tmp/arch/.PKGINFO"
tar -xzf "$prefix-x86_64.tar.gz" -C "$tmp"
[[ ! -e $tmp/bili-music/package-format && ! -e build/linux/x64/release/bundle/package-format ]]

for root in "$tmp/deb" "$tmp/rpm" "$tmp/arch"; do
  [[ $(<"$root/opt/bili-music/package-format") == "${root##*/}" ]]
  [[ $(readlink "$root/usr/bin/bilimusic") == /opt/bili-music/bilimusic ]]
  [[ -s $root/usr/share/icons/hicolor/256x256/apps/bilimusic.png ]]
  cmp scripts/linux/bilimusic.desktop "$root/usr/share/applications/bilimusic.desktop"
done
for app in "$tmp/"{deb/opt/,rpm/opt/,arch/opt/,}bili-music; do
  [[ -x $app/bilimusic ]]
  for item in bilimusic data lib; do
    diff -qr "build/linux/x64/release/bundle/$item" "$app/$item"
  done
done
