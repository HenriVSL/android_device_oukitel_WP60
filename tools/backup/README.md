# Full read-only backup of the WP60

Copies every partition except `userdata` over USB. Works with the phone locked and unrooted,
and writes nothing to its storage. Take one before unlocking or flashing.

**Never publish a backup.** It holds the IMEI, serial number and calibration data. Keep it on
an encrypted disk.

| File | Purpose |
|---|---|
| `phone-backup.sh` | Runs the whole backup |
| `mtk-readonly.py` | Starts mtkclient with the loader unmodified, writes and erases blocked |
| `verify-backup.py` | Checks sizes against the partition table, and contents against the stock pack |
| `mtk-restore.py` | Writes chosen partitions back, see [RESTORE.md](RESTORE.md) |

## What you need

- 20 GB free (the backup is about 13.4 GB).
- [mtkclient](https://github.com/bkerler/mtkclient) (used here: 2.1.4), its Python requirements,
  and its udev rules: copy `Setup/Linux/*.rules` to `/etc/udev/rules.d/` and run
  `sudo udevadm control --reload-rules`.
- The Oukitel stock pack for the build on the phone (`adb shell getprop ro.build.display.id`).
  Unzip two files from it: `download_agent/DA_BR.bin` and
  `preloader_g3355vmq_v1_gj_yj_s168_qd_v.bin`. They are proprietary, so they are not in this repo.

## Back up

1. Start the script. It waits up to 15 minutes for the phone to be unplugged.

       MTKCLIENT=~/mtkclient ./phone-backup.sh ~/wp60-backup DA_BR.bin preloader_g3355vmq_v1_gj_yj_s168_qd_v.bin

2. Unplug the phone and power it off completely. If it is already in this black-screen mode,
   just unplug it and wait a few seconds: **it shuts down by itself when the cable is pulled**, so
   there is no need to hold Power (seen on the WP60, 2026-12-29).
3. Hold **Volume Up + Volume Down** and plug it in. Let go after about 5 seconds. The screen
   stays black.
4. Leave the cable alone until the script exits. At 10 MB/s it takes about 30 minutes.
   Progress is in `~/wp60-backup.log`.
5. Check the result:

       python3 -I verify-backup.py ~/wp60-backup OUKITEL_WP60_EEA_V13_....zip

   Expect 0 missing and 0 wrong size. On an untouched phone no partition should differ from
   stock. `super` is only checked for size.
6. Unplug and wait a few seconds; the phone shuts down. Then start it normally. If it doesn't
   react, hold **Power** for about 15 seconds.

## Problems

| Symptom | What to do |
|---|---|
| The phone boots or shows charging | It wasn't fully off, or the buttons were pressed too late. Repeat from step 2 |
| `Please disconnect, start mtkclient and reconnect` | Old session: every mtkclient command needs a new connection. Unplug, wait a few seconds, connect again with both volume keys |
| `STALLED, stopping` | Same as above. No data arrived for 60 seconds |
| `DA XML Extensions failed`, then nothing | mtkclient was run directly. Use `phone-backup.sh` |
| `already holds a backup` | Choose a new output folder |

`DA XML Extensions failed` is why `mtk-readonly.py` exists. mtkclient patches the loader in RAM
when the phone's secure boot is off, as it is here. That patch fails with the V13 loader and
leaves reads hanging, and mtkclient's `--stock` option doesn't prevent it.

To write a backup back, see [RESTORE.md](RESTORE.md). `phone-backup.sh`, `mtk-readonly.py` and `verify-backup.py` can only read.
