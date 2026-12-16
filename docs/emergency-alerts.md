# Emergency alerts (RO-Alert, cell broadcast)

**Build 20261215 and older ones do not show emergency alerts.** Update to
20261216 or newer. The fix has not yet been confirmed with a real alert, so
keep another phone that receives them.

## What happened

On 2026-12-15 two real RO-Alert messages reached the phone and were dropped
without any sign for the user. The log shows:

```
RILD    : IpcRxIncomingCBMsg()
GsmCellBroadcastHandler: Can't create SmsCbHeader, ex = java.lang.IllegalArgumentException: Unsupported message type 88
GsmCellBroadcastHandler: Can't create SmsCbHeader, ex = java.lang.IllegalArgumentException: Unsupported GSM dataCodingScheme 109
```

## Cause

The Samsung RIL (`libsec-ril`) puts a 4 byte header before every page of a
message:

| Bytes | Content |
|---|---|
| 0-1 | length of the message, little-endian |
| 2-3 | length of the warning area coordinates, little-endian |
| 4... | the message as defined in 3GPP TS 23.041 |
| after it | the coordinates, if any |

Android expects the message alone. It read the length (88) as the message type
and dropped the page. Other ROMs that use a Samsung RIL binary may have the same
problem: look for the lines above in the log after an alert.

## Fix

`RILUtils.removeSamsungCellBroadcastHeader()` in `frameworks/opt/telephony`
removes the header when the two lengths match the size of the data. Messages
without the header are not changed. The coordinates are
left out, so an alert is always shown, without checking the area.

## What was tested

A made-up alert of 10 pages with the header, given to the cell broadcast service
on the phone: the same errors as above without the fix, the complete text with
it. This was done with the first version of the fix; since then only the handling
of the coordinates has changed. Not tested: a real alert, its sound, and the notification on the screen.

Nothing of this is a replacement for a phone that you know receives alerts.
