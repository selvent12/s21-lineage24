# Modem protocol reference

Technical details behind [Modem and IMS calls](modem-and-ims.md), for people who work on other Samsung devices with the same problem. Found by comparing with the stock IMS service, reading the RIL (`libsec-ril-impl.so`) and watching the messages to the modem in the kernel log. It is **not** official documentation, and other RIL versions can differ. The working code is `ImsModemBridge` in `device/samsung/universal2100-common`.

## 1. Message channel

Service `vendor.samsung.hardware.radio.channel.ISehRadioChannel/imsd` (second SIM: `imsd2`). `setCallback` is transaction 1, `send(byte[])` is transaction 2. On LineageOS the service exists, but nobody uses it.

| Offset | Content |
| --- | --- |
| 0-1 | total length, little endian |
| 2-3 | unused, 0 |
| 4 | main command, `0x70` for IMS |
| 5 | sub command |
| 6 | type, `3` = notification (`2` = response) |
| 7... | body |

Sub commands we know: `0x01` registration, `0x06` preference, `0x12` channel connected (seen in stock, we do not send it).

### Registration, `0x01`

Body of 268 bytes, all others 0:

| Offset in body | Content |
| --- | --- |
| 0 | 1 = registered, 0 = not registered |
| 1 | features: 1 VoLTE, 2 SMS over IMS, 4 RCS, 8 video, 0x20 CDPN |
| 2 | PDN type: 11 IMS, 1 Wi-Fi |
| 267 | Android network type: 13 LTE, 18 Wi-Fi, 20 NR |

### Preference, `0x06`

Body of 14 bytes. We send `00 00 00 00 03 01 01 01 01 00 00 00 01 03`:

| Offset in body | Content | Our value |
| --- | --- | --- |
| 0-3 | SMS: format, over IMS, write to UICC, fallback | 0 |
| 4 | voice domain on LTE | 3 = IMS preferred, CS secondary |
| 5 | voice domain on 3G | 1 = CS only |
| 6 | supplementary services domain | 1 |
| 7 | USSD domain | 1 = CS |
| 8 | emergency call preference | 1 = CS |
| 9-11 | SS CSFB, IMS support type, SRVCC version | 0 |
| 12 | VoLTE roaming | 1 |
| 13 | notification type | 3 |

If the RIL never receives this message, it writes an invalid voice domain (`ff ff`) to the modem. With it, the modem holds `03 00`.

## 2. Call list

`vendor.samsung.hardware.radio.network.ISehRadioNetwork/slot1` (`slot2`), method `setImsCallList(int serial, SehImsCall[] calls)`, transaction 18.

| Field | Content |
| --- | --- |
| `int state` | 0 active, 1 holding, 2 dialing, 3 alerting, 4 incoming, 5 waiting |
| `int type` | bits: 1 voice, 2 video, 8 emergency, 16 Wi-Fi, 32 remote ringback tone |
| `int isMt` | 1 = incoming |
| `int isMpty` | 1 = conference |
| `String number` | number + `-Y`. With `-N` the RIL does not forward the call |

Send the whole list after every change, and an empty list when the last call ends.

**Warning:** the interface in LineageOS `hardware/samsung` had this method without arguments, as a placeholder. Calling that version makes the RIL read memory that was never sent. Use the corrected interface in our `hardware/samsung` branch.

## 3. What the modem sees

Seen in the kernel log (`cpif`):

| Message | Meaning |
| --- | --- |
| `16 08` | registration, forwarded by the RIL. Answer `0x8000` = accepted, `0x8001` = error |
| `0a 2d` | voice domain |
| `02 06` | IMS call list |
| `02 14` | SRVCC state: 0 started, 1 completed |

## 4. What helped and what did not

VoLTE calls, Wi-Fi off, same place and SIM. These are single calls, not statistics:

| Sent to the modem | Result |
| --- | --- |
| nothing | silent after 68 s, no handover |
| registration | silent after 278 s, no handover |
| registration + preference | silent after 40 s, no handover |
| registration + preference + call list | **real SRVCC** after 23 s; the call stayed alive on 2G |

The call list is therefore what makes the handover possible. We did not test the call list alone.

After SRVCC this RIL reports only the SRVCC state, not that its calls changed. Android then never asks for the new 2G call, and it stays silent. Two commits in `frameworks/opt/telephony` fix that.

## 5. Other details

- The modem state is volatile: send everything again when the RIL reconnects, and the first state also when IMS is *not* registered. Otherwise the modem keeps what it heard before a crash.
- The bridge must run in the phone process (`com.android.phone`) to see all IMS calls.
- The same app tells Samsung's audio HAL about IMS calls: `g_call_state=32` (on), `16` (off) and `g_call_band=nb|wb|swb`. See [call volume](call-volume.md).
- An alternative is to forbid 2G during VoLTE, which we did on the [Galaxy M21](https://github.com/selvent12/m21-lineage-volte). It avoids the drop, but not where LTE really ends. The S21 does not need it.
- A GSM phone right next to a PC can disturb it. Our PC froze three times at the moment the phone was on 2G beside it; we suspect the USB disk, but did not prove it. Keep the phone 2-3 m away during call tests and record the log on the phone.
