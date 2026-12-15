#!/bin/bash
# Create your own signing keys. Keep them private and backed up: an update must be signed with the same keys.
# Usage: make-keys.sh <LineageOS source directory> <key directory>     (run it after the build)
set -euo pipefail
TOP=$(cd "${1:?usage: make-keys.sh <source directory> <key directory>}" && pwd); KEYS=${2:?missing key directory}
META=$TOP/out/target/product/o1s/obj/PACKAGING/target_files_intermediates/lineage_o1s-target_files/META
umask 077; mkdir -p "$KEYS"; cd "$KEYS"
make_key() { # name, bits, "pem" to keep the APEX payload key
    [ -e "$1.pk8" ] && return
    openssl genrsa -f4 "$2" 2>/dev/null > .tmp.pem
    openssl req -new -x509 -sha256 -key .tmp.pem -out "$1.x509.pem" -days 10000 -subj "/CN=$1"
    openssl pkcs8 -in .tmp.pem -topk8 -outform DER -out "$1.pk8" -nocrypt
    if [ "${3:-}" = pem ]; then mv .tmp.pem "$1.pem"; else rm .tmp.pem; fi
}
for k in releasekey platform shared media networkstack nfc bluetooth sdk_sandbox; do make_key $k 2048; done
for k in $(grep -v PRESIGNED "$META/apexkeys.txt" | sed -E 's/^name="([^"]*)\.apex".*/\1/'); do make_key "$k" 4096 pem; done
# Certificates of the apps inside the APEX modules
for k in $(grep -oE 'certificate="packages/modules/[^"]*/com\.android\.[^"]*\.x509\.pem"' "$META/apkcerts.txt" | sed -E 's#.*/(.*)\.x509\.pem"#\1#' | grep -v testapp | sort -u); do make_key "$k" 4096; done
echo "$(ls *.pk8 | wc -l) keys in $KEYS"
