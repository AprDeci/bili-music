#!/usr/bin/env bash
set -euo pipefail

tag=${1:?package version required}
sudo apt-get update
sudo apt-get install -y \
  clang cmake curl file imagemagick libarchive-tools \
  libayatana-appindicator3-dev libfuse2 libgtk-3-dev \
  libkeybinder-3.0-dev liblzma-dev libwebkit2gtk-4.1-dev \
  ninja-build pkg-config

(
  cd "$RUNNER_TEMP"
  curl -fsSL --retry 3 https://github.com/goreleaser/nfpm/releases/download/v2.49.2/nfpm_2.49.2_Linux_x86_64.tar.gz -o nfpm.tgz
  echo '494554fc9105c0bcea5c5e8e6cb9b4ac155ff5b22f27501c9e9e8d8803ca1c15  nfpm.tgz' | sha256sum -c -
  tar -xzf nfpm.tgz nfpm
)
export PATH="$RUNNER_TEMP:$PATH"

flutter pub get
bash scripts/package_linux.sh "$tag"
bash test/linux_packages_test.sh "$tag"
