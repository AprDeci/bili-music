#!/bin/bash
set -euo pipefail

tag=${1:?Expected release tag}
directory=${2:?Expected artifact directory}
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo 'Expected vX.Y.Z' >&2; exit 1; }
archive="bili-music-$tag-macos.dmg"
dmg="$directory/$archive"
feed="$directory/appcast.xml"
app=build/macos/Build/Products/Release/bilimusic.app
signer=build/macos/SourcePackages/artifacts/sparkle/Sparkle/bin/sign_update
plist="$app/Contents/Info.plist"
version=$(plutil -extract CFBundleVersion raw "$plist")
display=$(plutil -extract CFBundleShortVersionString raw "$plist")
[[ $tag == "v$display" && $version == "$display" ]] || { echo 'Tag and bundle versions must match' >&2; exit 1; }
[[ -s $dmg && -d $app/Contents/Frameworks/Sparkle.framework/XPCServices/Installer.xpc ]]
codesign --verify --deep --strict "$app"
: "${SPARKLE_PRIVATE_KEY:?Set the SPARKLE_PRIVATE_KEY secret}"
key=$SPARKLE_PRIVATE_KEY
unset SPARKLE_PRIVATE_KEY
signature=$(printf '%s' "$key" | "$signer" -f - -p "$dmg")
swift scripts/macos/verify_update.swift "$plist" "$dmg" "$signature"
length=$(stat -f '%z' "$dmg")
cat > "$feed" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>bilimusic</title>
    <item>
      <title>bilimusic $display</title>
      <sparkle:version>$version</sparkle:version>
      <sparkle:shortVersionString>$display</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
      <enclosure url="https://github.com/AprDeci/bili-music/releases/download/$tag/$archive" sparkle:edSignature="$signature" length="$length" type="application/octet-stream"/>
    </item>
  </channel>
</rss>
EOF
printf '%s' "$key" | "$signer" -f - "$feed"
printf '%s' "$key" | "$signer" -f - --verify "$feed"
