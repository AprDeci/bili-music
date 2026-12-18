#!/usr/bin/env bash
set -euo pipefail

mirror="$(dirname "${BASH_SOURCE[0]}")/../scripts/mirror_cnb_release.sh"
log=$(mktemp)
trap 'rm -f -- "$log"' EXIT
export log CNB_TOKEN=mock-token

gh() {
  case "$2" in
    view) printf '%s\n' '{"name":"Test","body":"Notes","isDraft":false,"isPrerelease":false}' ;;
    download)
      local file="$5/bili-music-v1.2.3-arm64-v8a.apk"
      printf 'fake APK' > "$file"
      for suffix in x86_64.AppImage amd64.deb x86_64.rpm x86_64.pkg.tar.zst x86_64.tar.gz; do
        local name="bili-music-v1.2.3-linux-$suffix" pattern
        for pattern in "$@"; do
          if [[ $name == $pattern ]]; then printf 'Linux' > "$5/$name"; break; fi
        done
      done
      if [[ $scenario == bad-hash ]]; then printf 'invalid' > "$file.sha256"; fi ;;
    *) return 1 ;;
  esac
}

git() {
  case "$1" in
    rev-parse) printf '1234567890123456789012345678901234567890\n' ;;
    fetch) printf 'fetch\n' >> "$log" ;;
    --config-env=*)
      case "$2" in
        ls-remote) if [[ $scenario == failed-upload ]]; then printf '1234567890\trefs/heads/main\n'; fi ;;
        push) printf 'push %s\n' "$4" >> "$log" ;;
        *) return 1 ;;
      esac ;;
    *) return 1 ;;
  esac
}

curl() {
  local method=PUT url='' out='' file='' auth='' body=''
  while (( $# )); do
    case "$1" in
      -X) method=$2; shift ;;
      -o) out=$2; shift ;;
      --url) url=$2; shift ;;
      --upload-file) file=$2; shift ;;
      --data-binary) body=$2; shift ;;
      -H) if [[ $2 == Authorization:* ]]; then auth=$2; fi; shift ;;
    esac
    shift
  done
  printf '%s %s\n' "$method" "$url" >> "$log"
  if [[ $method == PUT ]]; then
    [[ -z $auth && $url == https://storage.example/put && -s $file ]] || return 1
    if [[ $scenario == failed-upload ]]; then printf 500; else printf 200; fi
    return
  fi
  [[ $auth == 'Authorization: Bearer mock-token' ]] || return 1
  case "$method $url" in
    'GET '*/releases/tags/v1.2.3) printf 404 ;;
    'POST '*/asset-upload-url)
      jq -e '.size > 0 and .overwrite == true' <<< "$body" > /dev/null || return 1
      printf '%s' '{"upload_url":"https://storage.example/put","verify_url":"/verify?test=1"}' > "$out"
      printf 201 ;;
    'POST https://api.cnb.cool/verify?test=1&ttl=0') printf 204 ;;
    'POST '*/releases)
      jq -e '.draft and .tag_name == "v1.2.3"' <<< "$body" > /dev/null || return 1
      printf '%s' '{"id":"mock-release"}' > "$out"
      printf 201 ;;
    'PATCH '*/releases/mock-release)
      jq -e '.draft == false' <<< "$body" > /dev/null || return 1
      printf 204 ;;
    *) return 1 ;;
  esac
}
export -f gh git curl

scenario=success bash "$mirror" v1.2.3
calls=$(< "$log")
[[ $calls == *:refs/heads/main* && $calls == *:refs/tags/v1.2.3* && $calls == *'PATCH '* ]]
[[ $(grep -c '^PUT ' "$log") == 12 ]]

: > "$log"
if output=$(scenario=bad-hash bash "$mirror" v1.2.3 2>&1); then exit 1; fi
[[ $output == *'GitHub checksum mismatch'* && ! -s $log ]]

if output=$(scenario=failed-upload bash "$mirror" v1.2.3 2>&1); then exit 1; fi
calls=$(< "$log")
[[ $output == *'HTTP 500'* && $calls != *'PATCH '* && $calls != *:refs/heads/main* ]]
printf 'CNB release mirror checks passed.\n'
