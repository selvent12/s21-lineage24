# LineageOS 24.0 for Galaxy S21 Exynos (SM-G991B, `o1s`)

Unofficial, **experimental** build of LineageOS 24.0 (Android 17) for the Samsung Galaxy S21 with Exynos 2100. Not for the Snapdragon models, the S21+ or the S21 Ultra.

Made by [selvent12](https://github.com/selvent12) together with [Claude Code](https://claude.com/claude-code), Anthropic's coding agent, on top of the work of many other people (see [Credits](#credits)). Claude Code wrote most of the new code and these pages; selvent12 tested on the phone. Commits written with it carry a `Co-Authored-By: Claude` line.

It has been tested on **one phone with one operator**. We publish it to get feedback and logs.

## Before you install

- Unlocking the bootloader erases the phone and permanently trips Knox.
- Installing erases all data. Back up first. Back up the [EFS partitions](docs/installing.md#after-the-installation) too, right after the first start.
- **Emergency calls have not been tested.** Do not rely on this ROM as your only phone.
- **Do not rely on this ROM for emergency alerts** (RO-Alert and others). Build 20261215 and older ones silently drop them. Newer builds have a fix that no real alert has confirmed yet.
- The only firmware we tested on is `G991BXXSJHZC2` (One UI 7, Android 15).

## Status

The current build is **20261222**. The voice comes back at once after the loudspeaker is turned on or off, the kernel has the fix for the GhostLock security bug ([kernel security](docs/kernel-security.md)), and with two SIMs a call ringing on one SIM no longer changes the [call tuning](docs/modem-and-ims.md#two-sims) of a conversation on the other. Everything else is the same as in build 20261217. It starts after an update from build 20261217 without erasing data. One outgoing VoLTE call of 4 min 20 s, with the loudspeaker turned on and off, was made on this build: the voice came back at once, without cuts or echo. The number of dropped frames was not logged. **The two-SIM fix has not been tested on the phone, incoming calls have not been checked on this build, and most of the tests below were made on earlier builds.**

| Feature | State |
| --- | --- |
| Boot, SELinux enforcing, Wi-Fi, mobile data | works |
| VoLTE, incoming and outgoing (Vodafone RO) | works; longest call 67 min |
| Wi-Fi calling, incoming and outgoing (Vodafone RO) | works |
| Call waiting, hold and swap over IMS | worked in one test |
| VoLTE call continues on 2G (SRVCC) | worked in three calls, one of them on build 20261215; see [modem notes](docs/modem-and-ims.md) |
| Sound of received calls | earlier builds lost up to 22 % of the voice in some calls; under 1 % in the two calls checked on 20261216 (2 and 1.5 minutes) |
| Emergency alerts (RO-Alert, cell broadcast) | **broken up to build 20261215**; fixed since, checked with a made-up message but not yet with a real alert |
| SMS over IMS | works on Vodafone RO; messages from one Orange phone did not arrive, cause unknown |
| Two physical SIMs (both Vodafone RO) | works in a first test on 20261216: calls in both directions and received SMS on both SIMs; see [two SIMs](docs/modem-and-ims.md#two-sims) |
| Call volume, earpiece and loudspeaker | fixed, judged by ear; see [volume notes](docs/call-volume.md) |
| Automatic choice of the call tuning (narrowband/wideband) | works for outgoing calls; some incoming HD calls kept the narrowband tuning, changed in build 20261215, not yet confirmed |
| USB-C to HDMI, desktop mode, USB mouse | works at 1080p60 and 1440p60 through a Baseus hub; see [display notes](docs/external-display.md) |
| Cameras: photos on all lenses, 1080p and 4K video | works in short clips (up to 11 s), hardware H.264 encoder; longer recordings not tested |
| Fingerprint, speakers, Bluetooth music, rotation, proximity | works |
| Call audio over Bluetooth | works after choosing Bluetooth by hand in the call screen (one headset); see known problems |
| NFC | detects a bank card; payments not tested |
| Fast charging by cable | works |
| Wireless charging | works in fast mode on a 10 W pad, about 7 W received; 15 W pads not tested |
| GPS | works, 45 min of navigation; GPS and GLONASS only. Builds since 20261215 should also use Galileo and BeiDou; that worked when tried by hand |
| Automatic brightness | new curve in 20261217: brighter indoors, steadier in the dark; the curve was tried on the phone before the build, the steadiness is new and not judged yet |
| 5G | NSA connection seen; not tested further |

### Not tested

- Emergency calls
- Operators other than Vodafone RO (Orange RO and Digi RO are next)
- eSIM, roaming, video calls
- With two SIMs: a call on one SIM during a call on the other with Wi-Fi off, a longer conversation on SIM 2, sending SMS
- Echo at the other side with the loudspeaker at maximum
- NFC payments
- Sound over HDMI: the stream runs, nobody has listened to it yet

### Security

- The bootloader must be unlocked and Android Verified Boot verification is off, so changed system files are not detected at boot.
- StrongBox works: a key was created, used and attested on the phone.
- The kernel is Linux 5.4, which gets no more fixes upstream. See [kernel security](docs/kernel-security.md) for the CVEs we checked, fixed and left open.

### Known problems

- Builds before 20261217: if you insert or change SIMs while the phone is on, one SIM may stay without VoLTE and Wi-Fi calling until you restart the phone. We have not seen this on the S21, but it happened on our Galaxy M21 build, which has the same code. Build 20261217 has the fix, tested on the M21 only. See [two SIMs](docs/modem-and-ims.md#two-sims).
- Three problems have a fix since build 20261215 that is **not yet confirmed**. Please report if you still see them:
  - With a Bluetooth headset, a call started on the earpiece. Workaround: tap the audio button in the call screen and choose the headset; the Phone app asks for the "Nearby devices" permission the first time.
  - The on-screen keyboard did not open in an app whose window was moved from the monitor to the phone. Workaround: close the app from the recent apps and open it again.
  - Chrome (seen with version 159) could hang and then restart Android. The fix worked in a short test; see [Chrome and the native zygote](docs/chrome-native-zygote.md).
- Calls start quiet after a clean install (Android's default is 4 of 15). Raise the volume during a call, once on the earpiece and once on the loudspeaker.
- Some incoming calls end before the phone rings and show up as missed. In the
  case we could log, the network cancelled the call 0.26 s after announcing it.
- If the audio service restarts during a call, that call becomes quieter.
- A call in an app such as WhatsApp at the same time as a normal call may use the wrong sound tuning.

## Feedback

Good and bad results both help, above all from **other operators**. See [how to report and take logs](docs/reporting.md). Call logs contain phone numbers: do not post them publicly without cleaning them.

## Download and install

The ROM, recovery, vbmeta and `SHA256SUMS` are on the [releases page](https://github.com/selvent12/s21-lineage24/releases). See [how to install](docs/installing.md).

## Documentation

- [Installing](docs/installing.md)
- [Building this ROM](docs/building.md), from the exact sources we used
- [Modem and IMS calls](docs/modem-and-ims.md) and the [modem protocol reference](docs/modem-protocol.md)
- [Call volume](docs/call-volume.md)
- [Emergency alerts](docs/emergency-alerts.md)
- [External display and desktop mode](docs/external-display.md)
- [Chrome and the native zygote](docs/chrome-native-zygote.md)
- [Reporting problems and taking logs](docs/reporting.md)

## Sources

All changes are on the branch `s21-lineage-24.0` of these forks:

- [android_device_lineage_sepolicy](https://github.com/selvent12/android_device_lineage_sepolicy/commits/s21-lineage-24.0) (`device/lineage/sepolicy`)
- [android_device_samsung_o1s](https://github.com/selvent12/android_device_samsung_o1s/commits/s21-lineage-24.0) (`device/samsung/o1s`)
- [android_device_samsung_universal2100-common](https://github.com/selvent12/android_device_samsung_universal2100-common/commits/s21-lineage-24.0) (`device/samsung/universal2100-common`)
- [android_device_samsung_slsi_sepolicy](https://github.com/selvent12/android_device_samsung_slsi_sepolicy/commits/s21-lineage-24.0) (`device/samsung_slsi/sepolicy`)
- [android_external_wpa_supplicant_8](https://github.com/selvent12/android_external_wpa_supplicant_8/commits/s21-lineage-24.0) (`external/wpa_supplicant_8`)
- [android_frameworks_base](https://github.com/selvent12/android_frameworks_base/commits/s21-lineage-24.0) (`frameworks/base`)
- [android_frameworks_opt_telephony](https://github.com/selvent12/android_frameworks_opt_telephony/commits/s21-lineage-24.0) (`frameworks/opt/telephony`)
- [android_hardware_lineage_interfaces](https://github.com/selvent12/android_hardware_lineage_interfaces/commits/s21-lineage-24.0) (`hardware/lineage/interfaces`)
- [android_hardware_samsung](https://github.com/selvent12/android_hardware_samsung/commits/s21-lineage-24.0) (`hardware/samsung`)
- [android_hardware_samsung_slsi-linaro_exynos](https://github.com/selvent12/android_hardware_samsung_slsi-linaro_exynos/commits/s21-lineage-24.0) (`hardware/samsung_slsi-linaro/exynos`)
- [android_hardware_samsung_slsi-linaro_graphics](https://github.com/selvent12/android_hardware_samsung_slsi-linaro_graphics/commits/s21-lineage-24.0) (`hardware/samsung_slsi-linaro/graphics`)
- [android_kernel_samsung_universal2100](https://github.com/selvent12/android_kernel_samsung_universal2100/commits/s21-lineage-24.0) (`kernel/samsung/universal2100`)
- [android_lineage-sdk](https://github.com/selvent12/android_lineage-sdk/commits/s21-lineage-24.0) (`lineage-sdk`)
- [openeuicc](https://github.com/selvent12/openeuicc/commits/s21-lineage-24.0) (`packages/apps/OpenEUICC`)
- [android_packages_apps_Settings](https://github.com/selvent12/android_packages_apps_Settings/commits/s21-lineage-24.0) (`packages/apps/Settings`)
- [android_packages_modules_ImsMedia](https://github.com/selvent12/android_packages_modules_ImsMedia/commits/s21-lineage-24.0) (`packages/modules/ImsMedia`)
- [android_packages_modules_ImsStack](https://github.com/selvent12/android_packages_modules_ImsStack/commits/s21-lineage-24.0) (`packages/modules/ImsStack`)
- [android_packages_services_Telecomm](https://github.com/selvent12/android_packages_services_Telecomm/commits/s21-lineage-24.0) (`packages/services/Telecomm`)
- [android_packages_services_Telephony](https://github.com/selvent12/android_packages_services_Telephony/commits/s21-lineage-24.0) (`packages/services/Telephony`)
- [android_system_librustutils](https://github.com/selvent12/android_system_librustutils/commits/s21-lineage-24.0) (`system/librustutils`)

The two projects with Samsung files (`vendor/samsung/*`) are not copied here. They are taken from [exy2100](https://github.com/exy2100) at a fixed commit, and [a script](scripts/prepare-vendor.sh) makes the same changes as in our build.

- [default.xml](default.xml): all 1258 projects of the source tree at the exact commit of our build
- [sources.tsv](sources.tsv): repository and exact base commit of every project with local changes
- [commits.tsv](commits.tsv): every local commit, its author and the exact commit it was taken from

## Credits

- [LineageOS](https://github.com/LineageOS) and AOSP
- [exy2100](https://github.com/exy2100) (Atakan and others): device trees, kernel and vendor files this port is based on
- [Macktherealonereally](https://github.com/Macktherealonereally): most of the fixes in the device tree: RIL, eSIM, WPA3, charging, sepolicy, camera
- Pierre-Hugues Husson, borbelyvince, ExtremeXT, Flopster101, wenchangliu, mst8981, lukechang, Ankit Goyal, AyoungSim, Rajat Gupta: commits used here
- [krazey](https://github.com/krazey): earlier open-source IMS work on Samsung devices
- [OpenEUICC](https://github.com/estkme-group/openeuicc): eSIM manager

Not affiliated with LineageOS, Samsung or Anthropic.
