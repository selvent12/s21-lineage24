# Call volume

Calls were far too quiet on both the earpiece and the loudspeaker. Two
settings that the stock ROM sends to Samsung's audio HAL were missing. With
them, calls are loud **without any gain of our own**.

## Background

VoLTE and Wi-Fi calls use LineageOS' open-source IMS stack (ImsStack and
ImsMedia). The voice is decoded on the application processor and played as a
VoIP stream. The modem is not in the audio path. Samsung's closed audio HAL
still applies a call tuning from its DSP tables to this stream, but it has to
be told which one.

The numbers below are nominal values read from those tables
(`APDV_AUDIO_SLSI.bin`). We have not measured the sound pressure. The result
was judged by ear.

## Cause 1: only five of the eight volume steps were used

The HAL reads `ro.config.vc_call_vol_steps` on each volume change. The stock
ROM sets it to 8. Without it the HAL assumes 5, so the slider at maximum
stopped at level 4 of 0-7.

Narrowband tuning, in dB:

| Level | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| Earpiece | -10 | -6 | -3 | 0 | **+3** | +7 | +11 | **+14** |

| Slider at maximum | Before (level 4) | Now (level 7) |
|---|---|---|
| Earpiece, narrowband | +3 dB | +14 dB |
| Earpiece, wideband | -2 dB | +8 dB |
| Loudspeaker, narrowband | -9 dB | 0 dB |
| Loudspeaker, wideband | -10 dB | 0 dB |

Fix: `ro.config.vc_call_vol_steps=8` in `product.prop`.

## Cause 2: IMS calls used the tuning for VoIP apps

The HAL cannot tell an operator call over IMS from a call in an app. The stock
software tells it with audio parameters:

| Parameter | Effect |
|---|---|
| `g_call_state=32` | use the operator (Wi-Fi calling) tuning |
| `g_call_state=16` | back to the tuning for VoIP apps |
| `g_call_band=nb`, `wb`, `swb` | bandwidth of the codec |

`ImsModemBridge` sends the first two when IMS calls start and end.

## Codec bandwidth

Without `g_call_band` the HAL stays on the narrowband tuning. Its header gives
a limit of 3600 Hz, against 7100 Hz for wideband, so HD calls probably lose
their upper range. The wrong choice also costs level the other way round: the
wideband tuning is 6 dB quieter on the earpiece, and we heard that on a
narrowband call.

`ImsModemBridge` therefore follows the negotiated codec:

- At the start of a call telephony reports a preliminary codec with bandwidth
  0. This is ignored.
- The HAL applies the band when the audio is routed, so it has to be sent
  before that. In our logs the codec was known 59-800 ms earlier.
- The codec can change without a change of the call state, for example just
  after answering a waiting call. The bridge listens for that.
- After the last IMS call the band returns to `nb`, because circuit-switched
  calls use the same setting.

In the first day of use this worked on outgoing calls, but two of four incoming
HD calls kept the narrowband tuning, because telephony takes over the codec only
when the call is answered. The bridge now reads it while the phone is ringing.
**This last change is in build 20261215 and not yet confirmed.**

## What we tried first

We first added gain and a compressor in ImsMedia. It was louder, but at the
higher settings it sounded like a badly compressed MP3. The code is still
there and is off by default:
`persist.radio.imsmedia.speaker_gain_db` (loudspeaker only).

The compressor also exposed a short loud burst at hang-up: the microphone was
closed first, the HAL switched to the media path, and the voice was still
playing. Playback now stops first.

We deliberately do not raise the earpiece amplifier gain in `mixer_paths.xml`.
We found no speaker protection on that path, so it could distort or damage the
earpiece.

## Checking it on your phone

During a call at maximum volume:

```
adb shell getprop ro.config.vc_call_vol_steps
adb logcat -d | grep -E "diamondvoice_set_volume|Call Path Parameter IDX|Audio band"
```

Expected: `8`, then `volume:7`, and an index such as `0x900`:

- first digit: `9` operator tuning, `7` VoIP apps
- second digit: `0` narrowband, `4` wideband, `8` super-wideband
- last digit: `0` earpiece, `4` loudspeaker
