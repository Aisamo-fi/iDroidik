#!/bin/bash
# Host-only round trip, with a small stand-in for the release image.
set -eu
tools=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
printf 'abcdefghijk' > nand-a16
"$tools/split-image.sh" nand-a16 "image parts" 4 >/dev/null
"$tools/join-image.sh" "image parts" nand-a16 restored
cmp nand-a16 restored

# Reuse a download directory. Neither an old part nor a sidecar is image data,
# even when the optional whole-image checksum was not downloaded.
printf 'short' > nand-a16
"$tools/split-image.sh" nand-a16 "image parts" 4 >/dev/null
test "$(wc -l < "image parts/nand-a16.parts.sha256")" -eq 2
printf 'stale' > "image parts/nand-a16.part02"
printf 'extra' > "image parts/nand-a16.part00.tmp"
mv "image parts/nand-a16.whole.sha256" saved.sha256
"$tools/join-image.sh" "image parts" nand-a16 restored
cmp nand-a16 restored

# Neither gaps nor a corrupt part may replace an existing output file.
cp "image parts/nand-a16.parts.sha256" manifest
tail -n 1 manifest > "image parts/nand-a16.parts.sha256"
if "$tools/join-image.sh" "image parts" nand-a16 restored; then
    echo "join unexpectedly accepted a missing first part" >&2
    exit 1
fi
cmp nand-a16 restored
cp manifest "image parts/nand-a16.parts.sha256"
printf 'broken' > "image parts/nand-a16.part01"
if "$tools/join-image.sh" "image parts" nand-a16 restored; then
    echo "join unexpectedly accepted a corrupt part" >&2
    exit 1
fi
cmp nand-a16 restored
