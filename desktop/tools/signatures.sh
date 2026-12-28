#!/usr/bin/env bash
# Extract only signed databases from the official image. Never run its entrypoint.
set -euo pipefail
dest=desktop/build/signatures
mkdir -p "$dest"
docker pull clamav/clamav:stable
id=$(docker create clamav/clamav:stable)
trap 'docker rm -v "$id" >/dev/null' EXIT
for name in daily main bytecode; do
  docker cp "$id:/var/lib/clamav/$name.cvd" "$dest/" || docker cp "$id:/var/lib/clamav/$name.cld" "$dest/"
done
ls -lh "$dest"
