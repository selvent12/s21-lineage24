#!/bin/bash
# Bring the two Samsung vendor projects from the unmodified exy2100 commits to the state we build with.
# No Samsung files are stored in this repository: the changes come from their authors' repositories.
# Usage: prepare-vendor.sh <LineageOS source directory>
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
TOP=$(cd "${1:?usage: prepare-vendor.sh <LineageOS source directory>}" && pwd)
MACK=https://github.com/Macktherealonereally
export GIT_AUTHOR_NAME=build GIT_AUTHOR_EMAIL=build@localhost GIT_COMMITTER_NAME=build GIT_COMMITTER_EMAIL=build@localhost

start() { # project, base commit, expected tree
    cd "$TOP/$1"
    if [ "$(git rev-parse 'HEAD^{tree}')" = "$3" ]; then echo "$1: already prepared"; return 1; fi
    [ "$(git rev-parse HEAD)" = "$2" ] || { echo "$1: expected commit $2, found $(git rev-parse HEAD)" >&2; exit 1; }
    [ -z "$(git status --porcelain)" ] || { echo "$1: there are local changes" >&2; exit 1; }
}
pick() { # repository, commit
    git fetch -q --depth=2 "$1" "$2"
    git cherry-pick "$2" >/dev/null
}
finish() { # project, expected tree
    [ "$(git rev-parse 'HEAD^{tree}')" = "$2" ] || { echo "$1: the result differs from our build" >&2; exit 1; }
    echo "$1: ok, identical to our build"
}

P=vendor/samsung/universal2100-common T=1f8ed8859b1438d71921647f9dc4f4f3806a223c
if start $P 42057ecebddd52babebacb55a9a221a1ba333926 $T; then
    pick $MACK/proprietary_vendor_samsung_universal2100-common 2a4dedf11953afdd180ac769b433e112bcedbaef
    finish $P $T
fi

P=vendor/samsung/o1s T=0f9b83e7d465e00dd6d43d5656f445dbf5a85604
if start $P fcc9ba11c05d23706a4bf89fee6deb1a0ff67342 $T; then
    pick $MACK/proprietary_vendor_samsung_o1s b5bc7445aad7040b8e9e580afc77315c77e79583
    git am -q "$HERE"/patches/vendor_samsung_o1s/*.patch
    for lib in lib lib64; do
        "$TOP/prebuilts/extract-tools/linux-x86/bin/patchelf-0_17_2" --set-soname libsamsungSoundbooster_plus_sec.so \
            proprietary/vendor/$lib/soundfx/libsamsungSoundbooster_plus.so
    done
    git commit -q -am "o1s: Patch Soundbooster DT_SONAME to libsamsungSoundbooster_plus_sec.so"
    finish $P $T
fi
