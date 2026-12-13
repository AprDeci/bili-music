#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || -z $1 || $1 == -* ]]; then
  printf '用法：bash scripts/install_ios_test.sh <iPhone UDID>\n查看设备：xcrun devicectl list devices\n' >&2
  exit 2
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."
device=$1
bundle_id=com.example.bilimusic.test
build_dir="$PWD/build/ios-test"
app="$build_dir/Build/Products/Profile-iphoneos/Runner.app"

flutter build ios --profile --config-only --no-codesign
xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner \
  -configuration Profile -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath "$build_dir" -allowProvisioningUpdates \
  BILIMUSIC_PROFILE_BUNDLE_ID="$bundle_id" build

actual_id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")
if [[ "$actual_id" != "$bundle_id" ]]; then
  printf '拒绝安装：构建产物的 Bundle ID 为 %s，预期为 %s。\n' "$actual_id" "$bundle_id" >&2
  exit 1
fi

/usr/bin/codesign --verify --deep --strict "$app"
xcrun devicectl device install app --device "$device" "$app"
xcrun devicectl device process launch --device "$device" "$bundle_id"
