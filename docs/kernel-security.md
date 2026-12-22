# Kernel security

The kernel is Samsung's `universal2100` kernel on Linux **5.4.302**. That is the last 5.4 release: the 5.4 line reached its end of life in December 2025 and gets no more fixes upstream. Thousands of known CVEs are open in 5.4. We cannot check them all. This page says which ones we did check, and what came out.

How we checked: we compared each CVE with the options of the kernel that we build (its `.config`) and with the source. A CVE in a part that is not built cannot be used on this phone. "Not checked" means exactly that: no statement either way.

Last check: 2026-12-22.

## Fixed in our kernel

| CVE | Name | What | Since build |
|---|---|---|---|
| CVE-2026-43499 | GhostLock | Use after free in the PI futexes (`kernel/locking/rtmutex.c`). Any app can reach it, and public exploits for Android exist. We took the upstream fix `3bfdc63936dd` together with its follow-up `40a25d59e85b`, without which the first fix can crash the kernel. | 20261222 |

## Used in attacks on Android, already fixed in 5.4.302

We checked in the source that the fix is there.

| CVE | What |
|---|---|
| CVE-2025-38352 | Race in the CPU timers (`posix-cpu-timers`) |
| CVE-2024-53104 | USB cameras (`uvcvideo`) |
| CVE-2024-50302 | HID devices |
| CVE-2024-53150, CVE-2024-53197 | USB sound devices |
| CVE-2024-36971 | Network routes (`dst_negative_advice`) |

## Affected, not fixed

| CVE | Name | What | Why it is open |
|---|---|---|---|
| CVE-2026-99288 | NoisyTCP | A race in the TCP socket lookup. Someone on the network can make the kernel crash (the phone restarts). No takeover of the phone is known. | Not done yet. The upstream fix is `4e2b3ef19e0e` with `5b5d8f351dd9`. |

## Checked, not affected

| CVE | Name | Why not |
|---|---|---|
| CVE-2026-31431 | Copy Fail | Needs the crypto socket interface (`CONFIG_CRYPTO_USER_API_AEAD`), which is not built. |
| CVE-2026-145930 | Dirty Wrap | Needs kernel TLS (`CONFIG_TLS`), which is not built. |
| CVE-2026-46300 | Fragnesia | Needs unprivileged user namespaces (`CONFIG_USER_NS`, not built) and ESP in TCP, which 5.4 does not have. |
| CVE-2026-46242 | Bad Epoll | The bug came with kernel 6.4. |
| nf_tables bugs, e.g. CVE-2024-1086, CVE-2026-23272 | | `CONFIG_NF_TABLES` is not built. |

## Not checked

- **Dirty Frag** (CVE-2026-43284, CVE-2026-43500), in the IPsec (ESP) code, which is built. It seems to need network rights that apps do not have without user namespaces, but we have not checked whether an app could get there through the IPsec service of Android.
- All other CVEs of the 5.4 line, including the Samsung and Arm drivers (GPU, Wi-Fi, camera and others), which upstream lists do not cover.

## Other notes

- The kernel source has a backport of the fix for the `act_pedit` page cache bug. That part (`CONFIG_NET_ACT_PEDIT`) is not built, so the fix changes nothing here.
- The kernel is built with `CONFIG_IO_URING`: it is on by default in 5.4 and the configuration does not turn it off. Many past kernel bugs were in io_uring. We have not changed it.
