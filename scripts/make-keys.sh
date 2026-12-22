#!/bin/bash
# Create your own signing keys. Keep them private and backed up: an update must be signed with the same keys.
# Usage: make-keys.sh <LineageOS source directory> <key directory>     (run it after the build)
set -euo pipefail
TOP=$(cd "${1:?usage: make-keys.sh <source directory> <key directory>}" && pwd); KEYS=${2:?missing key directory}
META=$TOP/out/target/product/o1s/obj/PACKAGING/target_files_intermediates/lineage_o1s-target_files/META
umask 077; mkdir -p "$KEYS"; chmod 700 "$KEYS"; cd "$KEYS"
# The private key in the clear must not stay behind when the script stops
trap 'rm -f .tmp.pem ./*.pk8.tmp ./*.pem.tmp' EXIT
make_key() { # name, bits, "pem" to keep the APEX payload key
    # An existing private key is never replaced: builds signed with it could not be updated any more.
    # A run that was cut off before the .pk8 was written left no key: it is made again.
    if [ -s "$1.pk8" ]; then
        [ -s "$1.x509.pem" ] || { echo "$1.pk8 exists without $1.x509.pem: restore it from your backup" >&2; exit 1; }
        if [ "${3:-}" = pem ] && [ ! -s "$1.pem" ]; then
            openssl pkcs8 -inform DER -nocrypt -in "$1.pk8" -out "$1.pem.tmp" && mv "$1.pem.tmp" "$1.pem"
        fi
        return
    fi
    [ ! -s "$1.pem" ] || { echo "$1.pem exists without $1.pk8: restore it from your backup" >&2; exit 1; }
    rm -f "$1.x509.pem"
    openssl genrsa -f4 "$2" 2>/dev/null > .tmp.pem
    openssl req -new -x509 -sha256 -key .tmp.pem -out "$1.x509.pem" -days 10000 -subj "/CN=$1"
    openssl pkcs8 -in .tmp.pem -topk8 -outform DER -out "$1.pk8.tmp" -nocrypt
    # The .pk8 first: a .pem can be made again from it
    mv "$1.pk8.tmp" "$1.pk8"
    if [ "${3:-}" = pem ]; then mv .tmp.pem "$1.pem"; else rm .tmp.pem; fi
}
for k in releasekey platform shared media networkstack nfc bluetooth sdk_sandbox; do make_key $k 2048; done
while read -r k; do make_key "$k" 4096 pem; done < <(grep -v PRESIGNED "$META/apexkeys.txt" | sed -E 's/^name="([^"]*)\.apex".*/\1/')
# Certificates of the apps inside the APEX modules
while read -r k; do make_key "$k" 4096; done < <(grep -oE 'certificate="packages/modules/[^"]*/com\.android\.[^"]*\.x509\.pem"' "$META/apkcerts.txt" | sed -E 's#.*/(.*)\.x509\.pem"#\1#' | grep -v testapp | sort -u)
echo "$(ls *.pk8 | wc -l) keys in $KEYS"
