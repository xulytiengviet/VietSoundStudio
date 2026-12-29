#!/usr/bin/env bash
# Run the upstream updater in a disposable container. Export only its ClamAV databases.
set -euo pipefail
dest=desktop/build/signatures
mkdir -p "$dest"
image=clamav/clamav@sha256:9234a767ae79dcafedd3027e434316a1aba9c57465127b2c65692402efde740a
docker pull "$image"
id=$(docker create --entrypoint /bin/sh "$image" -ec '
  printf "%s\n" "DatabaseDirectory /var/lib/clamav" "DatabaseMirror database.clamav.net" "MaxAttempts 2" > /tmp/vss.conf
  freshclam --config-file=/tmp/vss.conf --stdout
  ls -l /var/lib/clamav/
')
trap 'docker rm -v "$id" >/dev/null' EXIT
docker start -a "$id"
for name in daily main bytecode; do
  docker cp "$id:/var/lib/clamav/$name.cld" "$dest/" || docker cp "$id:/var/lib/clamav/$name.cvd" "$dest/"
done
ls -lh "$dest"
