# Modem and IMS calls

## The problem

In our first tests VoLTE calls went silent after 23 s to 5 min. The phone had
moved from LTE to 2G in the middle of the call, with good LTE signal, and
nobody had handed the call over.

LineageOS runs IMS on the application processor. The modem only sees data
packets. On the stock ROM, Samsung's IMS service tells the modem that IMS is
registered and that a call is running. The Samsung RIL used here does not
implement `IRadioIms`, the standard Android interface for this, so nobody told
it.

## The fix: ImsModemBridge

A small app in `device/samsung/universal2100-common/ImsModemBridge`. It runs in
the phone process, follows the IMS state and sends it over the Samsung
interfaces that the RIL already offers:

| Information | Interface |
|---|---|
| Voice preference: IMS on LTE, circuit-switched on 2G/3G | `ISehRadioChannel/imsd` |
| IMS registration and its access (LTE, NR or Wi-Fi) | `ISehRadioChannel/imsd` |
| List of IMS calls and their state | `ISehRadioNetwork.setImsCallList` |

Messages on the channel: 2 bytes length (little endian), 2 unused bytes, main
command `0x70`, sub command (`0x01` registration, `0x06` preference), type `3`
(notification), body. The modem answers; we saw result `0x8000` for accepted.

Each call in the list has a state, type bits (voice 1, video 2, emergency 8,
Wi-Fi 16), direction, conference flag and number. The RIL only forwards calls
whose number ends in `-Y`.

All fields and messages are described in the [modem protocol reference](modem-protocol.md).

The preference and the registration alone did not help: calls still dropped
to 2G silently. With the call list the modem performed a real **SRVCC**
(handover of the running call to 2G).

## Sound after the handover

The call then survived, but was silent. After SRVCC Android must ask the RIL
for its calls again, and it waits for a notification that this RIL never
sends. Two commits in `frameworks/opt/telephony` ask directly and repeat for
up to 2 s if the list is still empty.

Result: in two test calls the voice continued after the switch to 2G, which
came 42 s and 226 s into the call. IMS registered again 4-5 s after hang-up.
A third call, on build 20261215, moved to 2G 11 s after the answer and continued
until a normal hang-up 28 s later. The first query found the call at once, so the
repeated query has not been needed yet.

## Why does the phone leave LTE at all?

Not known. SRVCC is ordered by the network. Here it happened on some calls
with good LTE signal, while a 10 minute call on the same cell stayed on LTE.
We have not compared with a stock phone at the same place.

## Other call fixes

| Symptom | Cause | Fix |
|---|---|---|
| No sound for a whole incoming call | The player gave up when the output stream needed more than 100 ms to start | ImsMedia keeps it and waits |
| Distorted voice | The network sent 12 voice frames per packet, the jitter buffer held 11 | Limit raised to 15 |
| Short cuts in the voice | The timestamps of the sender jumped when the call was answered. The frames were then played about 24 ms after they arrived instead of 60 ms, and later ones were dropped | The jitter buffer restores the delay and plays a late frame instead of dropping it (20261215-2) |
| Voice missing all the time, or for seconds | Packets that stop and start again, or take longer from some moment on, were late for the whole call | The jitter buffer makes the delay longer when frames are late again and again, and shorter when it is not needed (20261216) |
| Voice late for a long time | The jitter buffer could grow over its maximum when two corrections came together | It keeps to its limits (20261217; tested on the PC, where the old code went over the maximum in 108 of 144 simulated cases) |
| Voice late for up to 20 s after the loudspeaker is turned on or off | When the output is opened again, the received voice piles up for 0.2 to 0.3 s and was played late, the delay only got shorter frame by frame | These frames are skipped at once (20261222; first on our Galaxy M21 build) |
| Hard gaps for lost packets | The platform AMR decoder cannot hide a lost frame | ImsMedia repeats the last sound and fades it out (20261215-2) |
| Extra delay | We offered `maxptime` 240 ms | ImsStack now offers 20 ms |

With the larger limit and the new `maxptime`, a later test call dropped no
frames, but other calls did. In two calls between the S21 and a Galaxy M21 the
S21 dropped 1480 of 6666 (20261215-2) and 967 of 8536 frames, although the
network lost none. From the counters in the log, the packets seem to have
stopped for about 240 ms every 0.73 s. The code of AOSP loses a similar part in a
simulation: without silence frames it makes the delay longer only when more than
35 % of the voice is dropped.

A call on 20261216 had the same pattern. The phone dropped 33 frames until it had
adapted and then none for more than a minute; 39 of 4250 in the whole call. The
network lost another 204 frames, which the phone can only hide.

At the end of each call the log has a line with the result:

```
[Stop] concealed frames[..], cut samples[..], underruns[..]
```

## Two SIMs

Tested on 17 December 2026 with build 20261216 and two physical SIMs, both
Vodafone RO. Both were inserted with the phone on and were ready in about 15
seconds, without a restart.

| Test | SIM 1 | SIM 2 |
| --- | --- | --- |
| Registered for calls (IMS) | Wi-Fi, then LTE | Wi-Fi, then LTE |
| Outgoing call rings, Wi-Fi on | yes | yes |
| Incoming call rings, Wi-Fi on | yes | yes |
| Outgoing call rings, Wi-Fi off | yes | yes |
| Incoming call rings, Wi-Fi off | yes | yes |
| SMS received | yes | yes |

- SIM 2 was already on LTE during all of its calls, also with Wi-Fi on.
- A call to SIM 2 came in during a conversation on SIM 1. That conversation
  lasted 225 seconds and went on without losing a packet. SIM 1 was on Wi-Fi at
  that time.
- After Wi-Fi was turned off, SIM 1 was registered on LTE again in 2 to 3 seconds.
- Except for that conversation, the calls ended before anyone answered, so the
  sound on SIM 2 has not been checked.
- Not tested: a call on one SIM during a call on the other with Wi-Fi off, and
  sending SMS.

**Call tuning with two SIMs (20261222):** the audio HAL has one setting for
the band (narrowband or wideband) for both SIMs. A call ringing on one SIM
during a conversation on the other set the band of the ringing call, and the
band was not set back when that call ended. The band now comes from the active
call on either SIM, and from a ringing call only when no call is active. Checked
in a code review, **not yet tested on the phone**.

Android turned mobile data off when the second SIM appeared. Choose the SIM for
mobile data in the settings.

**Known problem before build 20261217:** on our Galaxy M21 build, which has the same code, SIM 2
registered with the network after both SIMs were inserted with the phone on, but
Android was not told. Calls from SIM 2 then went over the old network (2G/3G)
instead of VoLTE or Wi-Fi. A restart fixed it. The cause is the timing when the
IMS service of a slot stops and starts again quickly, so it can happen on the
S21 too. Build 20261217 has the fix. On the M21 both SIMs registered every time
after it, but the exact timing was not caught again, and the S21 has not been
tested. With older builds, restart the phone after you insert or change a SIM.

## Limits

- Tested only with Vodafone RO.
- **Emergency calls have not been tested.** From reading the code, Android tries
  them over IMS (VoLTE) first while the IMS service is ready, and should fall
  back to 2G if that fails. The fallback has never run on this phone and may
  take several seconds. The preference sent to the modem asks for
  circuit-switched emergency calls, but it does not change Android's choice.
- Not tested: video calls, and calls that move between Wi-Fi and LTE.

## Checking it on your phone

```
adb logcat -b all -d | grep -E "ImsModemBridge|SRVCC"
```

`Registration: 13` is LTE, `18` is Wi-Fi, `20` is 5G. `Calls:` shows
state/type/incoming/conference, without the number.
