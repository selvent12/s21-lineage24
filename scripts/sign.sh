#!/bin/bash
# Sign the finished build with your own keys and create the installable zip, recovery and vbmeta.
# Usage: sign.sh <LineageOS source directory> <key directory> <output directory>
set -euo pipefail
TOP=$(cd "${1:?usage: sign.sh <source directory> <key directory> <output directory>}" && pwd)
KEYS=$(cd "${2:?missing key directory}" && pwd); mkdir -p "${3:?missing output directory}"; OUT=$(cd "$3" && pwd)
cd "$TOP"
W=$(mktemp -d -p "$OUT"); L=$(mktemp -d /tmp/keys.XXXXXX); trap 'rm -rf "$W" "$L"' EXIT; export TMPDIR=$W
# The path of the OTA key is stored in the ROM: use a neutral one instead of your home directory
ln -s "$KEYS" "$L/o1s"; KEYS=$L/o1s
HOST=$TOP/out/host/linux-x86; export PATH=$HOST/bin:$TOP/prebuilts/jdk/jdk21/linux-x86/bin:$PATH
TF=out/target/product/o1s/obj/PACKAGING/target_files_intermediates/lineage_o1s-target_files
DATE=$(date +%Y%m%d); ZIP=lineage-24.0-$DATE-UNOFFICIAL-o1s.zip
ARGS=(-o -d "$KEYS")
# Every other certificate with a key of the same name
while read -r cert; do
    k=$(basename "$cert")
    if [ -e "$KEYS/$k.pk8" ]; then ARGS+=(-k "$cert=$KEYS/$k"); fi
done < <(grep -oE 'certificate="[^"]+\.x509\.pem"' $TF/META/apkcerts.txt | sed -E 's/certificate="(.*)\.x509\.pem"/\1/' | sort -u)
while read -r a; do
    k=$KEYS/${a%.apex}; [ -e "$k.pem" ] || { echo "no key for $a" >&2; exit 1; }
    ARGS+=(--extra_apks "$a=$k" --extra_apex_payload_key "$a=$k.pem")
done < <(grep -v PRESIGNED $TF/META/apexkeys.txt | sed -E 's/^name="([^"]*)".*/\1/')
# The build adds a finished recovery image, which the signing tool would use as it is, with the public test key.
# Without it the tool builds the recovery again, with your key.
cp $TF.zip "$W/unsigned.zip"; zip -qd "$W/unsigned.zip" BOOTABLE_IMAGES/recovery.img
sign_target_files_apks "${ARGS[@]}" "$W/unsigned.zip" "$OUT/signed-target_files.zip"
# No app may keep a public test key (the certificates of build/make/target/product/security)
unzip -qo "$OUT/signed-target_files.zip" 'SYSTEM/*.apk' 'SYSTEM_EXT/*.apk' 'PRODUCT/*.apk' 'VENDOR/*.apk' 'ODM/*.apk' -d "$W/apks" 2>/dev/null || true
for c in build/make/target/product/security/*.x509.pem; do
    openssl x509 -in "$c" -outform DER | sha256sum | cut -d' ' -f1
done > "$W/test-certs"
n=0
while read -r apk; do
    n=$((n + 1))
    # An app that cannot be checked stops the script too
    certs=$(apksigner verify --print-certs "$apk" | awk '/certificate SHA-256 digest/ {print $NF}')
    [ -n "$certs" ] || { echo "no certificate found: ${apk#$W/apks/}" >&2; exit 1; }
    if grep -qxFf "$W/test-certs" <<< "$certs"; then
        echo "signed with a test key: ${apk#$W/apks/}" >&2; exit 1
    fi
done < <(find "$W/apks" -name '*.apk')
[ "$n" -gt 0 ] || { echo "no apps found in the signed build" >&2; exit 1; }
echo "$n apps checked, none with a test key"
ota_from_target_files --path "$HOST" --backup=true -k "$KEYS/releasekey" "$OUT/signed-target_files.zip" "$OUT/$ZIP"
# Check that the recovery really trusts your key and not the test key
unzip -qo "$OUT/signed-target_files.zip" IMAGES/recovery.img IMAGES/vbmeta.img -d "$W"
unpack_bootimg --boot_img "$W/IMAGES/recovery.img" --out "$W/r" >/dev/null
mkdir "$W/rd"; (cd "$W/rd"; zcat ../r/ramdisk | toybox cpio -idu 2>/dev/null) || true
unzip -qj "$W/rd/system/etc/security/otacerts.zip" -d "$W/certs"
cmp "$W/certs/releasekey.x509.pem" "$KEYS/releasekey.x509.pem"
[ ! -e "$W/certs/testkey.x509.pem" ] || { echo "the recovery still trusts the test key" >&2; exit 1; }
# The images to flash once with Odin or Heimdall, named like the zip of this run
mv "$W/IMAGES/recovery.img" "$OUT/recovery-$DATE.img"; mv "$W/IMAGES/vbmeta.img" "$OUT/vbmeta-$DATE.img"
cd "$OUT" && sha256sum "$ZIP" "recovery-$DATE.img" "vbmeta-$DATE.img" | tee SHA256SUMS
