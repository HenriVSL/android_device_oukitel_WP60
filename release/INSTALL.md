# LineageOS 24.0 + Infinity X for the Oukitel WP60 (unofficial)

LineageOS 24.0 (Android 17) with Project Infinity X features. **Test build:** for
people who can recover their own phone. You do this at your own risk. Neither
LineageOS nor Project Infinity X made or supports this build.

**Tested only from Linux, on one phone (WP60 EEA, 8 GB / 256 GB).** The Windows
steps below have not been tried by us.

| Download | What |
|---|---|
| `...-gapps.zip` | With Google Play ([MindTheGapps](https://gitlab.com/MindTheGapps/vendor_gapps)) |
| `...-vanilla.zip` | Without Google apps (**untested**) |

Each download holds `super.img`, three small `vbmeta` files, the install scripts
(`install.sh`, `install.bat`), this guide and `SHA256SUMS`. The image files have the
same names as in Oukitel's own package, so keep them in their own folder.

`super.img` also holds Oukitel's stock V14 vendor files, with corrected copies of
four camera libraries. Everything else (kernel, modem, bootloader) stays stock and
stays on your phone.

## Before you start

1. **Installing erases everything on the phone.** Copy off what you want to keep.
2. **Be on stock V14 first.** Check Settings > About phone: the build must contain
   `EEA_V14`. Other versions are untested.
3. Download Oukitel's stock V14 package too. It is your way back.
4. Charge to at least 50 % and use a good USB cable.
5. Install [Android platform tools](https://developer.android.com/tools/releases/platform-tools)
   (`adb`, `fastboot`).

**Never:**
- lock the bootloader while this ROM is on the phone. It may not start again.
- use "Format All" in a flashing tool. It erases the IMEI and calibration data.

## 1. Unlock the bootloader (once)

This erases the phone.

1. Settings > About phone: tap the build number seven times.
2. Settings > System > Developer options: turn on **OEM unlocking** and **USB
   debugging**.
3. Connect the phone and run:

       adb reboot bootloader
       fastboot flashing unlock

4. The phone asks for about 5 seconds: **press Volume Up to accept.** fastboot says
   OKAY even if you were too late, so check:

       fastboot getvar unlocked

   It must say `yes`. If not, repeat step 3.

## 2. Unpack

Unpack the zip into an empty folder. You need about 5 GB of free space. The install
script checks the files for you; to do it by hand on Linux:

    sha256sum -c SHA256SUMS

## 3. Install

Put the phone in the bootloader (`adb reboot bootloader`) and run the script in the
folder with the unpacked files. It checks the files and the phone first.

- **Linux:** `./install.sh`
- **Windows:** `install.bat` (untested). `fastboot.exe` must be in the PATH or in the
  same folder.

### The same by hand

    fastboot getvar current-slot

It must say `a`. If it says `b`, stop: this has only been tried on slot A.

    fastboot flash vbmeta_a vbmeta.img
    fastboot flash vbmeta_system_a vbmeta_system.img
    fastboot flash vbmeta_vendor_a vbmeta_vendor.img
    fastboot flash super super.img
    fastboot erase userdata
    fastboot erase metadata
    fastboot reboot

Flashing `super.img` takes about 3 minutes. If any step reports an error, don't
restart the phone: repeat that step first.

The phone shows a warning that the bootloader is unlocked. That is normal.

## 3b. Windows, with Oukitel's flashing tool (UNTESTED)

Unlock the bootloader first, step 1. Without it the phone will refuse to start.

1. Unpack Oukitel's V14 package.
2. Replace `super.img`, `vbmeta.img`, `vbmeta_system.img` and `vbmeta_vendor.img`
   in it with ours.
3. Load the scatter file, choose **Download Only**, and tick only `super`,
   `vbmeta_a`, `vbmeta_system_a`, `vbmeta_vendor_a` and `userdata`.
4. If the phone doesn't get past the start screen, erase `userdata` and `metadata`
   with the fastboot commands above.

If you try this, please tell us how it went.

## Updating later

Your data stays, if you keep to the same version (with or without Google apps):

    adb reboot bootloader
    ./install.sh update          (Windows: install.bat update)

Changing between the two versions needs a full install, which erases the phone.

## Going back to stock

Flash Oukitel's complete V14 package (with their own `super.img` and `vbmeta`
files) with their tool, **Download Only**, then erase `userdata` and `metadata`.
Lock the bootloader only after stock has started normally, or leave it unlocked.

## What works

Checked on our phone, version with Google apps: calls, VoLTE, SMS, mobile data
(4G and 5G), two SIMs at once, Wi-Fi, GPS, NFC (detects cards), fingerprint, face
unlock, all four cameras, video, sound, Play Store, Bluetooth calls and music, sleep
(about 1 % battery in 9 to 13 hours untouched).

Extras for this phone:
- **Brighter torch** switch in Settings > System, off by default. It more than doubles
  the torch current (350 mA instead of 152 mA), which is above Oukitel's setting.
- Night vision lamp button in the camera app (lens **N**)
- Side key actions for short, long and double press (off until you choose them)
- 12 / 108 MP switch, and truer colours in warm light than stock
- Lift to wake that ignores small shakes

## Known limits

- Not tested: NFC payments, calls on the second SIM, standalone 5G (SA).
- FM radio: only static on our phone. Oukitel's own app uses wired headphones as the
  antenna. We haven't tested with any; it probably needs plain analog USB-C ones, not
  an adapter with its own sound chip (DAC).
- The version without Google apps is built from the same source but **untested**.
- No Play Integrity: banking and payment apps may refuse to run.
- Always-on display is turned off, because this screen can't show it without
  draining the battery.
- Wi-Fi calling and glove mode don't work.
- No updates over the air. The built-in updater doesn't work for this phone.
- Test build: root access over USB can be turned on in Developer options.

## Credits

LineageOS, Project Infinity X, MindTheGapps, and the people behind the MediaTek IMS
and RevampedFMRadio projects.
