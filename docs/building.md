# Building this ROM

[`default.xml`](../default.xml) lists all 1258 projects of our source tree, each at the **exact commit** we built with. Changes made later in other people's repositories do not change the result. If one of them deletes a repository or rewrites its history, a commit may become unavailable; please open an issue then.

| Projects | Where they come from |
| --- | --- |
| 20 with our changes | branch `s21-lineage-24.0` of the forks at [selvent12](https://github.com/selvent12) |
| 2 with Samsung files (`vendor/samsung/*`) | unmodified commits of [exy2100](https://github.com/exy2100); a script adds the changes |
| the rest | LineageOS, AOSP and OpenEUICC, unmodified |

[sources.tsv](../sources.tsv) and [commits.tsv](../commits.tsv) list every changed project and every commit with its origin.

## What you need

- 64-bit Linux. We used Ubuntu 24.04 with 32 GB of RAM. The first stage (Soong) needs more than that, so set up swap or zram.
- Several hundred GB of free disk space.
- The packages from the LineageOS build guides, plus `git-lfs` and the [`repo`](https://gerrit.googlesource.com/git-repo) tool.

## Steps

1. Download the source:

   ```
   mkdir lineage24 && cd lineage24
   repo init -u https://github.com/selvent12/s21-lineage24 -b main --git-lfs
   repo sync -c -j4
   git clone https://github.com/selvent12/s21-lineage24 ../s21-lineage24
   ```

2. Prepare the Samsung files. The script takes the changes from their authors, applies ours, and stops if the result is not identical to what we built with:

   ```
   ../s21-lineage24/scripts/prepare-vendor.sh .
   ```

3. Build:

   ```
   source build/envsetup.sh
   breakfast o1s
   m target-files-package otatools
   ```

4. Create your own signing keys, once. Keep them private and make a copy: later updates must be signed with the same keys.

   ```
   ../s21-lineage24/scripts/make-keys.sh . ~/.android-certs
   ```

5. Sign the build. The installable zip, `recovery`, `vbmeta` and their `SHA256SUMS` end up in `../signed`. The script stops if an app still has a public test key:

   ```
   ../s21-lineage24/scripts/sign.sh . ~/.android-certs ../signed
   ```

Your zip will not be byte-for-byte identical to ours, because keys and build dates differ. It also cannot be installed as an update over our builds without erasing the data, for the same reason.

## Following newer LineageOS changes

`default.xml` does not move by itself. To update, take the current LineageOS `lineage-24.0` manifest and rebase the `s21-lineage-24.0` branches on it. That combination is then untested.
