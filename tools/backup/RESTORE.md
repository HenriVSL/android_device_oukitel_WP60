# Restoring the WP60

**Status 2026-12-29: writing over USB (C) was refused on the locked phone.** Reading worked, but
Oukitel's loader turned down a write of the unchanged `logo` before any data was sent. The loader
checks the bootloader lock, so this is probably why; retry once unlocked. **Until C has worked
once, don't count on it.** Nothing else here has been tried on this phone. The commands come from the V13 stock pack, the
strings in the V13 bootloader, mtkclient's source, and restores done on a different MediaTek
phone. Update this file after the first real use.

## Never

- **Never use "Format All"** (or "Format All + Download") in SP Flash Tool. It erases the IMEI
  and calibration data.
- **Never relock the bootloader** (`fastboot flashing lock`) unless every partition is untouched
  stock. A locked phone refuses to start anything else.
- **Never write back `seccfg`.** The backup holds the *locked* state, so this is a relock.
- **Never switch to slot B** (`fastboot set_active b`) on a phone that never took an update. All of
  slot B's boot partitions are empty from the factory.
- **Never write `nvram`, `nvdata`, `nvcfg`, `proinfo`, `persist`, `protect1` or `protect2` from
  another phone**, or without a reason. Flashing a ROM doesn't touch them.
- **Never write the preloader or the partition table** to fix a boot problem. ROM flashing doesn't
  change them.
- **Don't mix firmware versions.** Keep `vbmeta*`, `boot`, `vendor_boot` and `super` from one pack.
  V12 is signed with a different key from V13 and V14. Going from V14 back to V13 will probably
  need a data wipe.

If a step fails, stop. Don't try the next one without understanding why.

## Which way to use

| What the phone does | Use |
|---|---|
| Android or recovery starts, but badly | A. Factory reset |
| Reaches the fastboot screen | B. fastboot |
| Black screen or endless restarts, no fastboot | C. USB download mode |
| C fails | D. SP Flash Tool |
| Boots, but IMEI, Wi-Fi address or sensors are gone | E. Per-phone partitions |

With more than one phone connected, add `-s <serial>` to every `adb` and `fastboot` command.

## A. Factory reset

Power off, then hold **Volume Up + Power** for recovery, and choose *Wipe data/factory reset*. Do this
too after changing between stock and our ROM: neither can read the other's encrypted data.

## B. Back to stock with fastboot

Needs an unlocked bootloader. Unzip the stock pack that matches the backup, and go into its folder.

    adb reboot bootloader
    fastboot getvar product
    fastboot getvar unlocked        # must be yes
    fastboot getvar current-slot    # these steps are for slot a. If it says b, stop

If only our ROM was flashed, only `super` changed. This is enough:

    fastboot flash super super.img

If the boot partitions were changed too, write them from the same pack:

    for p in boot vendor_boot dtbo vbmeta vbmeta_system vbmeta_vendor; do
      fastboot flash ${p}_a $p.img || break
    done

Then do a factory reset (A) and restart. The first start can take several minutes.

`init_boot` is empty on this phone and needs nothing.

## C. USB download mode

This needs no working Android or bootloader, but probably an unlocked one (see the top). It works like the backup, but writes.

    export MTKCLIENT=~/mtkclient
    ./mtk-restore.py DA_BR.bin preloader_g3355vmq_v1_gj_yj_s168_qd_v.bin \
        boot_a=~/wp60-backup/boot_a.bin vbmeta_a=~/wp60-backup/vbmeta_a.bin

1. Write only what is broken. The script lists what it will overwrite and waits for `RESTORE`.
   It refuses `seccfg`, the partition table and the preloader.
2. Phone off, hold **Volume Up + Volume Down**, plug in, let go after 5 seconds.
3. Don't touch the cable until it exits.
4. Unplug, wait a few seconds (the phone shuts down), and connect again the same way. Read the partitions back and
   compare them before starting the phone:

       python3 mtk-readonly.py r boot_a,vbmeta_a /tmp/boot_a.bin,/tmp/vbmeta_a.bin \
           --loader DA_BR.bin --preloader preloader_g3355vmq_v1_gj_yj_s168_qd_v.bin
       cmp /tmp/boot_a.bin ~/wp60-backup/boot_a.bin

   Files from the stock pack are often shorter than the partition; `cmp` then stops with
   `EOF on` the shorter file, which is fine.
5. Unplug, wait a few seconds, and start the phone. If it doesn't react, hold Power 15 seconds.

`super` can be written this way from the backup's `super.bin` (12 GB, about 20 minutes or more).
If fastboot works, B is quicker. A sparse `super.img` must first be converted with `simg2img`.

If the phone is stuck restarting into recovery, writing the backup's `misc.bin` can clear it.

## D. SP Flash Tool

MediaTek's own tool, version 6. Use the stock pack's `download_agent/flash.xml` and connect as in C.
Choose **Download Only**, never a Format option. Untick `preloader` and `preloader_backup`.
Writing `userdata` wipes the phone.

## E. Per-phone partitions

Only when the IMEI or calibration is really lost, and only from a backup of **the same phone**.
First back up the damaged state to a new folder.

    OWN_BACKUP=yes ./mtk-restore.py DA_BR.bin preloader_....bin \
        nvram=~/wp60-backup/nvram.bin nvdata=~/wp60-backup/nvdata.bin nvcfg=~/wp60-backup/nvcfg.bin

Start with these three. Add `protect1`, `protect2`, `proinfo` or `persist` only if something is
still missing.

## Afterwards

`adb shell getprop ro.build.display.id` shows the expected build. Check the IMEI (`*#06#`), Wi-Fi,
Bluetooth, mobile network, camera and fingerprint reader.
