# External display and desktop mode

Tested with a Baseus UltraJoy hub (BS-OH118), a 1440p60-capable monitor and a
USB mouse.

| Symptom | Cause | Fix |
|---|---|---|
| Kernel panic as soon as HDMI sound starts | Wrong `dma-arwrapper` addresses in `exynos2100.dts` (`0x101144xx` instead of `0x1a5144xx`) | Corrected from the stock device tree |
| Mouse pointer disappears on the monitor | The hardware composer allowed 16 pixel wide layers, the display hardware needs 32 | Minimum raised to 32 |
| Text too small | Android computes 125 dpi for the monitor | Default of 213 dpi for 1080p and 1440p, 320 for 4K. Works at 1440p |

1920x1080 and 2560x1440 at 60 Hz work. This hub uses two DisplayPort lanes, so
4K would be limited to 30 Hz; 4K has not been tested.

A different size can be set with `adb shell wm density <value> -d <display>`.
