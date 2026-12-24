#!/usr/bin/env bash
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }

tag=${1:-}
[[ $# == 1 && $tag =~ ^v[0-9][A-Za-z0-9._-]*$ ]] || fail 'Expected a release tag such as v1.2.3.'
: "${CNB_TOKEN:?Set the CNB_TOKEN repository secret before mirroring a release.}"

api=https://api.cnb.cool
repo=aprdeci/bili-music
releases="$api/$repo/-/releases"
remote="https://cnb.cool/$repo.git"
directory=$(mktemp -d)
trap 'rm -rf -- "$directory"' EXIT
response="$directory/response.json"
mkdir "$directory/assets"

cnb_request() {
  local method=$1 url=$2
  shift 2
  [[ $url == "$api/"* ]] || fail 'Refusing to send the CNB token outside api.cnb.cool.'
  status=$(curl -q -gsS --proto '=https' --connect-timeout 30 --max-time 120 \
    -X "$method" -o "$response" -w '%{http_code}' \
    -H "Authorization: Bearer $CNB_TOKEN" -H 'Accept: application/vnd.cnb.api+json' \
    "$@" --url "$url") || fail "CNB $method request failed before receiving a response."
}

require_success() {
  [[ $status =~ ^20[014]$ ]] || fail "$1 failed (HTTP $status)."
}

send_asset() {
  local file=$1 name=${1##*/} payload upload verify
  printf 'Uploading %s to CNB\n' "$name"
  payload=$(jq -cn --arg name "$name" --argjson size "$(wc -c < "$file")" \
    '{asset_name: $name, size: $size, overwrite: true, ttl: 0}')
  cnb_request POST "$release_url/asset-upload-url" -H 'Content-Type: application/json' --data-binary "$payload"
  require_success "Requesting upload URL for $name"
  upload=$(jq -er '.upload_url | strings | select(startswith("https://"))' "$response")
  verify=$(jq -er '.verify_url | strings | select(length > 0)' "$response")
  if [[ $verify == /* && $verify != //* ]]; then verify="$api$verify"; fi
  [[ $verify == "$api/"* && $verify != *'#'* ]] || fail 'CNB returned an invalid upload confirmation URL.'
  if [[ $verify == *\?* ]]; then verify+='&ttl=0'; else verify+='?ttl=0'; fi

  status=$(curl -q -gsS --proto '=https' --connect-timeout 30 --max-time 1200 \
    -o /dev/null -w '%{http_code}' -H 'Content-Type: application/octet-stream' \
    --upload-file "$file" --url "$upload") || fail "Upload failed for $name."
  require_success "Upload for $name"
  cnb_request POST "$verify"
  require_success "Upload confirmation for $name"
}

release=$(gh release view "$tag" --json name,body,isDraft,isPrerelease)
jq -e '.isDraft == false and .isPrerelease == false' <<< "$release" > /dev/null \
  || fail "Only published, stable GitHub releases can be mirrored: $tag"

kinds=('*.apk' '*.exe' '*.ipa' '*.dmg' '*.AppImage' '*.deb' '*.rpm' '*.pkg.tar.zst' '*-linux-x86_64.tar.gz')
patterns=(--pattern appcast.xml --pattern appcast.xml.sha256)
for kind in "${kinds[@]}"; do patterns+=(--pattern "$kind" --pattern "$kind.sha256"); done
gh release download "$tag" --dir "$directory/assets" "${patterns[@]}"

files=()
for file in "$directory/assets/"*; do
  name=${file##*/}
  [[ -f $file && ( $name == appcast.xml || $name =~ ^[A-Za-z0-9][A-Za-z0-9._-]*\.(apk|exe|ipa|dmg|AppImage|deb|rpm|pkg\.tar\.zst|tar\.gz)$ ) ]] || continue
  [[ -s $file ]] || fail "Empty release asset: $name"
  hash=$(sha256sum < "$file")
  hash=${hash%% *}
  if [[ -f $file.sha256 ]]; then
    expected=''
    read -r expected _ < "$file.sha256" || :
    [[ ${expected,,} == "$hash" ]] || fail "GitHub checksum mismatch: $name"
  else
    printf '%s  %s\n' "$hash" "$name" > "$file.sha256"
  fi
  files+=("$file" "$file.sha256")
done
(( ${#files[@]} > 0 )) || fail "No installers found in GitHub Release $tag."

git fetch --no-tags 'https://github.com/AprDeci/bili-music.git' "refs/tags/$tag"
target=$(git rev-parse 'FETCH_HEAD^{commit}')
basic=$(printf 'cnb:%s' "$CNB_TOKEN" | base64 | tr -d '\r\n')
printf '::add-mask::%s\n' "$basic"
export CNB_GIT_AUTH="Authorization: Basic $basic"
auth=--config-env=http.https://cnb.cool/.extraHeader=CNB_GIT_AUTH
heads=$(git "$auth" ls-remote --heads "$remote")
if [[ -z $heads ]]; then git "$auth" push "$remote" "$target:refs/heads/main"; fi
git "$auth" push "$remote" "FETCH_HEAD:refs/tags/$tag"
unset CNB_GIT_AUTH basic

cnb_request GET "$releases/tags/$tag"
if [[ $status == 404 ]]; then
  payload=$(jq -c --arg tag "$tag" --arg target "$target" \
    '{tag_name: $tag, target_commitish: $target, draft: true, name, body}' <<< "$release")
  cnb_request POST "$releases" -H 'Content-Type: application/json' --data-binary "$payload"
fi
require_success 'Finding or creating the CNB release'
release_id=$(jq -er '.id | strings' "$response")
[[ $release_id =~ ^[A-Za-z0-9_-]+$ ]] || fail 'CNB did not return a valid release ID.'
release_url="$releases/$release_id"

for file in "${files[@]}"; do send_asset "$file"; done
payload=$(jq -c '{draft: false, name, body, make_latest: "legacy"}' <<< "$release")
cnb_request PATCH "$release_url" -H 'Content-Type: application/json' --data-binary "$payload"
require_success 'Publishing the CNB release'
printf 'CNB mirror published for %s: https://cnb.cool/%s/-/releases\n' "$tag" "$repo"
