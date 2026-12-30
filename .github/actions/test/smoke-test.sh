#!/usr/bin/env bash
set -euo pipefail

image=${1:?missing image}
platform=${2:?missing platform}
# The runtime image has no OCI version label. The PR job supplies BEETS_VERSION.
version=${3:-${BEETS_VERSION:?missing Beets version}}
run=(docker run --rm --network none --platform "$platform")

echo "Checking Beets $version on $platform"
output=$("${run[@]}" "$image" beet --version)
if ! grep -Fxq "beets version $version" <<< "$output"; then
  printf 'Unexpected Beets version output:\n%s\n' "$output" >&2
  exit 1
fi

echo "Checking installed dependencies and bundled plugins"
"${run[@]}" -i "$image" sh -eu <<'PLUGINS'
  python3 -m pip check
  workdir=$(mktemp -d)
  mkdir "$workdir/music"
  export BEETSDIR="$workdir"
  printf "plugins: [tidalv1, nohirescd, beatport4, importreplace]\nlibrary: %s/library.db\ndirectory: %s/music\n" \
    "$workdir" "$workdir" > "$workdir/config.yaml"
  output=$(beet version)
  printf "%s\n" "$output"
  for plugin in tidalv1 nohirescd beatport4 importreplace; do
    printf "%s\n" "$output" | sed -n "s/^plugins: //p" | tr ", " "\n" | grep -Fx "$plugin"
  done
  beet tidalv1 --help
  beet nohirescd
PLUGINS

if [[ "$version" == 2.15.* ]]; then
  echo "Checking Filetote sidecar import"
  "${run[@]}" -i "$image" sh -eu <<'FILETOTE'
  BEETSDIR=$(mktemp -d)
  export BEETSDIR
  mkdir "$BEETSDIR/incoming" "$BEETSDIR/music"
  cd "$BEETSDIR"
  cat > config.yaml <<EOF
plugins: [filetote]
library: $BEETSDIR/library.db
directory: $BEETSDIR/music
import:
  copy: yes
paths:
  default: Test Album/track
filetote:
  extensions: .log
  paths:
    ext:log: \$albumpath/\$old_filename
EOF
  ffmpeg -loglevel error -f lavfi -i anullsrc -t 1 incoming/track.flac
  printf "filetote sidecar smoke test\n" > incoming/rip.log
  beet version | grep -Fx "plugins: filetote"
  beet import -A incoming
  test -f "music/Test Album/track.flac"
  cmp incoming/rip.log "music/Test Album/rip.log"
FILETOTE
fi

echo "Checking UMASK and config ownership"
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
mkdir "$test_dir/config"
run+=(-v "$test_dir/config:/config")

check_umask() {
  local mask=$1 expected=$2 actual
  local options=()
  if [[ "$mask" != default ]]; then
    options=(-e "UMASK=$mask")
  fi
  actual=$("${run[@]}" "${options[@]}" "$image" sh -eu -c '
    touch /config/test-file
    stat -c "%a" /config/test-file
    rm /config/test-file
  ')
  if [[ "$actual" != "$expected" ]]; then
    echo "UMASK=$mask expected $expected, got $actual" >&2
    exit 1
  fi
  echo "UMASK=$mask produced $actual"
}

check_umask 0077 600
check_umask 0022 644
check_umask default 664

# Restore ownership through the entrypoint and verify both overrides.
"${run[@]}" -e PUID="$(id -u)" -e PGID="$(id -g)" "$image" true
owner=$(stat -c '%u:%g' "$test_dir/config")
if [[ "$owner" != "$(id -u):$(id -g)" ]]; then
  echo "PUID/PGID overrides did not restore config ownership (got $owner)" >&2
  exit 1
fi
