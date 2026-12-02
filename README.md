# KOReader user patch: battery shows 0% on Kobo firmware 6

A small [KOReader user patch](https://github.com/koreader/koreader/wiki/User-patches) for Kobo devices on firmware 6.x where KOReader always reports the battery as **0%**.

## The problem

Kobo firmware 6.0 renamed the battery node from `/sys/class/power_supply/bd71827_bat` to `/sys/class/power_supply/battery`. KOReader still looks for the old name on these models:

- Kobo Libra Colour
- Kobo Clara BW
- Kobo Clara Colour
- Kobo Elipsa 2E

With the node missing, three things go wrong:

1. The battery level always reads 0%.
2. KOReader thinks the device is always charging.
3. Because these devices must not suspend while charging, KOReader skips suspend forever. The reader looks asleep but keeps draining the battery until it is empty.

The third point is the serious one. Details and logs are in [koreader/koreader#16422](https://github.com/koreader/koreader/issues/16422).

## What the patch does

At start-up, if the battery node KOReader is configured for does not exist and `/sys/class/power_supply/battery` does, the patch:

- points KOReader's battery level and charging status at the new node,
- drops the cached 0% reading,
- resets the charging LED, which KOReader had switched on based on the wrong "always charging" state.

It only reads from sysfs and changes paths inside the running KOReader. It does not modify any file on the device.

## Installation

1. Copy `2-kobo-fw6-battery-sysfs.lua` to `.adds/koreader/patches/` on the reader (create the `patches` folder if it does not exist).
2. Restart KOReader.
3. Check that the status bar shows the real battery level.

To confirm suspend works again, put the reader to sleep unplugged and look in `.adds/koreader/crash.log` for `Kobo suspend: going to sleep`. A repeating `skipping the suspend request` line means the patch is not active.

## Safe to leave installed

The patch does nothing when the configured battery node exists. That covers both ways the underlying problem can go away:

- **KOReader fixes it upstream.** Once KOReader picks the right node itself, the patch finds nothing to change and exits.
- **You downgrade the firmware.** The old `bd71827_bat` node is back, so the patch exits as well.

If a future firmware renames the node again, the patch logs a warning and leaves everything alone. The battery would show 0% again, but nothing else breaks. If the patch itself ever fails to load, KOReader shows an "Error applying patch" message and starts normally.

You can delete the file at any time; there is nothing to undo.

## Testing

Tested on a Kobo Libra Colour with firmware 6 (beta) and a current KOReader build: the battery level is shown correctly. The same path fallback was confirmed by other users on a Libra Colour and a Clara Colour (firmware 6.0.279225) in the discussion of [koreader/koreader#16423](https://github.com/koreader/koreader/pull/16423), including normal overnight suspend.

It has not been tested on the Clara BW or the Elipsa 2E.

## Disclaimer

This patch was written by an AI model, **Claude Fable 5.2**, from the analysis in the issue linked above, and then tried on a real device by the repository owner. It is provided as is, without warranty of any kind. Use it at your own risk.
