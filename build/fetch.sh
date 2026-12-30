#!/bin/sh
# fetch URL CHECKSUMS [NAME]
# Downloads URL into the current directory and checks its SHA-256 against the line for NAME
# (by default the downloaded file's name) in the CHECKSUMS file, or against CHECKSUMS itself
# when that file holds a single hash.
set -eu
url=$1
sums=$2
file=$(basename "$url")
name=${3:-$file}
curl -fsSL --retry 3 -o "$file" "$url"
expected=$(curl -fsSL --retry 3 "$sums" | awk -v n="$name" '
  NF == 1 { print $1; exit }
  { f = $2; sub(/^[*]/, "", f); sub(/^\.\//, "", f) }
  f == n { print $1; exit }')
if [ -z "$expected" ]; then
  echo "fetch: no checksum for $name in $sums" >&2
  exit 1
fi
echo "$expected  $file" | sha256sum -c -
