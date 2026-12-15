# Chrome and the native zygote

Status: with the `system/librustutils` change, Chrome worked in a short test on
the phone. The `frameworks/base` change is in build 20261215 and has not been
confirmed yet.

Symptom: pages in Chrome 159 may not load, other apps may not start for about a
minute, and after a few minutes Android restarts by itself.

1. Chrome starts its sandboxed processes from a native app zygote
   (`zygote_next`), which is new in Android 17.
2. That process drops every capability it knows, up to number 40
   (`CAP_CHECKPOINT_RESTORE`, added in Linux 5.9). This 5.4 kernel stops at 39
   and answers `EINVAL`. The new code treats that as fatal and aborts. The
   classic zygote simply stops at the first `EINVAL`.
3. `system_server` retries the connection for a minute, on the thread that
   starts all app processes. Chrome gives up with
   `Timed out waiting for GPU channel`.
4. Each failed retry leaves a socket open. After about 30,000 of them,
   `system_server` has no file descriptors left, hangs, and the watchdog
   restarts Android.

| Project | Change |
|---|---|
| `system/librustutils` | A capability the kernel does not know counts as "not in the bounding set" |
| `frameworks/base` | The retry loop closes its socket when the connection fails |

Other devices with a kernel older than 5.9 are probably affected too.
