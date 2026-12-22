# Installing

Only for the **SM-G991B** (Exynos). We tested on stock firmware `G991BXXSJHZC2`.

Unlocking the bootloader erases the phone and permanently trips Knox. Installing this ROM erases it again.

## First installation

1. Download the ROM, `recovery`, `vbmeta` and `SHA256SUMS` from the [releases page](https://github.com/selvent12/s21-lineage24/releases) and check them:

   ```
   sha256sum -c SHA256SUMS
   ```

2. Unlock the bootloader and start the phone in Download mode. We used Heimdall on Linux:

   ```
   heimdall flash --RECOVERY recovery-20261217.img --VBMETA vbmeta-20261217.img --no-reboot
   ```

3. Start **straight into recovery**: Volume Up + Power, with USB plugged in. If stock starts first, it restores its own recovery.
4. **Factory reset > Format data**.
5. **Apply update > Apply from ADB**, then on the PC:

   ```
   adb sideload lineage-24.0-20261217-UNOFFICIAL-o1s.zip
   ```

6. Optional, Google apps: answer **Yes** to the question about additional packages, choose **Apply from ADB** again and sideload [MindTheGapps 17.0.0 arm64](https://github.com/MindTheGapps/17.0.0-arm64/releases) **before the first start**. Accept the warning about the signature: the package is not signed with our key.
7. **Reboot system now**. The first start takes a few minutes.

## Updating

Sideload the new zip and reboot. The Google apps stayed in our updates up to 20261217; if they are missing, sideload them again. No erasing is needed between builds from this page, because they are signed with the same key:

```
SHA-256 of the certificate: 87:FA:4A:61:40:9F:78:8A:40:4B:A3:F2:66:E8:70:7C:72:FC:49:35:D3:38:E3:57:07:06:6F:00:9E:49:81:DC
```

From any other ROM, or from a build that you made yourself, format data first.

## After the installation

- **Back up the EFS partitions.** They hold the IMEI and the modem calibration, and cannot be replaced if something damages them later. The ROM does not write to them during installation. In the developer options enable *USB debugging* and *Rooted debugging*, then on the PC (Linux or macOS):

  ```
  adb root
  for p in efs sec_efs cpefs persistent; do adb pull /dev/block/by-name/$p $p.img; done
  ```

  Keep the files in a safe place and never share them. Then turn *Rooted debugging* and *USB debugging* off again: with them on, anyone with your unlocked phone and a cable gets full access.
- Raise the call volume during a call, once on the earpiece and once on the loudspeaker. It starts low.
- Something does not work? See [how to report and take logs](reporting.md).
