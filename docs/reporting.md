# Reporting results

Reports that something **works** are useful too.

Please include:

- build date, phone model (SM-G991B) and the stock firmware it was on before
- country, operator, SIM or eSIM
- VoLTE, Wi-Fi calling or 2G; 4G or 5G
- what you did, what happened, and the **exact time**
- whether it happens again

## Logs

Logs are overwritten quickly, so take them right after the problem. Enable USB
debugging in the developer options. Before testing calls, enlarge the buffers:

```
adb logcat -G 16M
```

After the problem:

```
adb logcat -b all -d -v threadtime > log.txt
```

After an unexpected reboot also:

```
adb shell dumpsys dropbox --print SYSTEM_LAST_KMSG > last_kmsg.txt
```

## Privacy

These logs can contain phone numbers, message contents, SIM and device
identifiers, IP addresses and Wi-Fi names. Do not attach a raw log to a public
post. This hides long numbers, but not everything:

```
sed -E 's/[0-9]{7,}/XXXXXXX/g' log.txt > log-clean.txt
```

It does not hide numbers written with spaces or dashes, MAC addresses, Wi-Fi
names, e-mail addresses, the SIP addresses of the calls (`sip:...`, `tel:...`)
or location coordinates. Read through the result, or post only the lines around
the problem.

## Useful tests

1. Calls in both directions over LTE (Wi-Fi off) and over Wi-Fi, longer than 5 min
2. Earpiece and loudspeaker at maximum: loud enough, distorted? Does the other
   side hear an echo?
3. A second incoming call during a call
4. SMS in both directions
5. A WhatsApp call after a normal call
6. Calls through a Bluetooth headset
7. With two SIMs and Wi-Fi off: call one SIM during a call on the other

**Never call emergency numbers to test.**
