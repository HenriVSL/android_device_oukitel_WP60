# Restoring the WP60

**Status 2026-12-29:** reading and writing over USB (C) work on the WP60 once the bootloader is
**unlocked**; tested by writing `logo` over itself and reading it back. While the phone was locked,
the loader refused the same write. The other ways (A, B, D, E) have not been tried on this phone:
they come from the V13 stock pack, the bootloader's own strings, and a different MediaTek phone.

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

Power off, then start the phone while holding **Volume Down** for recovery, and choose *Wipe
data/factory reset*. (Holding **Volume Up** opens the factory test mode instead; seen on V13.) Do this
too after changing between stock and our ROM: neither can read the other's encrypted data.

## B. Back to stock with fastboot

Needs an unlocked bootloader. Unzip the stock pack that matches the backup, and go into its folder.

    adb reboot bootloader           # Android running, USB debugging on
    fastboot reboot bootloader      # or: from "fastboot" in the recovery menu
    fastboot getvar is-userspace    # must be no
    fastboot getvar product         # g3355vmq_v1_gj_yj_s168_qd_v
    fastboot getvar unlocked        # must be yes
    fastboot getvar current-slot    # these steps are for slot a. If it says b, stop

"Fastboot" in the recovery menu is Android's own version (fastbootd: `is-userspace: yes`, product
`WP60`). These steps are for the bootloader's fastboot.

If only our ROM was flashed, only `super` changed. This is enough:

    fastboot flash super super.img

If the boot partitions were changed too, write them from the same pack:

    for p in boot vendor_boot dtbo vbmeta vbmeta_system vbmeta_vendor; do
      fastboot flash ${p}_a $p.img || break
    done

Then do a factory reset (A) and restart. The first start can take several minutes.

`init_boot` is empty on this phone and needs nothing.

## C. USB download mode

This needs no working Android or bootloader, but the bootloader must be unlocked.
It works like the backup, but writes one partition per connection.

    export MTKCLIENT=~/mtkclient
    ./mtk-restore.py DA_BR.bin preloader_g3355vmq_v1_gj_yj_s168_qd_v.bin \
        boot_a=~/wp60-backup/boot_a.bin

1. Write only what is broken. The script lists what it will overwrite and waits for `RESTORE`.
   It refuses `seccfg`, the partition table and the preloader.
2. Phone off, hold **Volume Up + Volume Down**, plug in, let go after 5 seconds.
3. Don't touch the cable until it says `WRITTEN`. `REFUSED` means nothing was written.
4. Repeat for each partition: unplug, wait a few seconds (the phone shuts down), connect again the
   same way. Then read them back and compare, before starting the phone:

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

    OWN_BACKUP=yes ./mtk-restore.py DA_BR.bin preloader_....bin nvram=~/wp60-backup/nvram.bin

Do the same for `nvdata` and `nvcfg`, and start with these three. Add `protect1`, `protect2`, `proinfo` or `persist` only if something is
still missing.

## Afterwards

`adb shell getprop ro.build.display.id` shows the expected build. Check the IMEI (`*#06#`), Wi-Fi,
Bluetooth, mobile network, camera and fingerprint reader.
