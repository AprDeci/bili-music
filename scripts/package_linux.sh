#!/usr/bin/env bash
set -euo pipefail

tag=${1:-}
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.-]+)?$ ]] || { echo 'Expected a tag such as v1.2.3' >&2; exit 1; }
cd "$(dirname "$0")/.."
bash scripts/package_appimage.sh "$tag"

export VERSION=${tag#v}
prefix="build/artifacts/bili-music-$tag-linux"
bundle=build/linux/x64/release/bundle
[[ -x $bundle/bilimusic && -s $bundle/lib/libapp.so && -s $bundle/data/icudtl.dat ]]
echo deb > build/linux/package-format
nfpm package -f scripts/linux/nfpm.yaml -p deb -t "$prefix-amd64.deb"
echo rpm > build/linux/package-format
nfpm package -f scripts/linux/nfpm.yaml -p rpm -t "$prefix-x86_64.rpm"
arch_version=${VERSION/-/pre}
echo arch > build/linux/package-format
VERSION=${arch_version//-/_} \
  nfpm package -f scripts/linux/nfpm.yaml -p archlinux -t "$prefix-x86_64.pkg.tar.zst"
tar -czf "$prefix-x86_64.tar.gz" --transform='flags=r;s,^bundle,bili-music,;s,^LICENSE$,bili-music/LICENSE,' \
  LICENSE -C build/linux/x64/release bundle
