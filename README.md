# Oukitel WP60

**LineageOS 24.0 + Infinity X for the Oukitel WP60 (unofficial).** Android 17 device
tree, built with [Project Infinity X features](https://github.com/HenriVSL/lieppos-infx).
Neither LineageOS nor Project Infinity X made or supports this build.

**Want to install it?** Read **[release/INSTALL.md](release/INSTALL.md)** and use the
files under Releases. It is a test build, tried on one phone, from Linux only.

| | |
|---|---|
| SoC | MediaTek MT6855, PowerVR BXM-8-256 |
| Memory | 8 GB RAM, 256 GB UFS |
| Stock firmware | `OUKITEL_WP60_EEA_V14_20261106` (Android 14 vendor, first API level 31) |
| Kernel | stock 5.10.252 |
| Partitions | A/B, dynamic; this ROM has only been used on slot A |

## How it works

Only `system`, `system_ext` and `product` are built. `vendor`, `vendor_dlkm`,
`odm_dlkm` and the whole boot chain are Oukitel's stock V14. No kernel source or
kernel changes are involved.

| Directory | What |
|---|---|
| `boostd/` | small daemon: memory and CPU boost for touch and heavy graphics |
| `camera/`, `tools/make-camera-fixes.py` | white balance fix for warm light and RAW support, made from your own copy of the stock libraries |
| `nightlamp/` | lamp of the night vision camera, for the button in the camera app |
| `keylayout/`, `overlay-static/` | the programmable side key |
| `ims/` | VoLTE |
| `bt_audio/` | Bluetooth music output that works with the stock vendor |
| `fmradio/` | FM radio (only static without wired headphones as the antenna; not tested with them) |
| `patches/` | changes to other projects, applied by `tools/prepare-tree.sh` |
| `tools/backup/` | full backup and restore with mtkclient. Make a backup before you unlock |
| `manifests/` | exact source versions of the 2026-12-30 build |
| `release/` | install guide and scripts |
| `torch/` | switch for a brighter torch, off by default |

Chips, datasheets and lamp limits: [HARDWARE.md](HARDWARE.md).

## Building

You need about 300 GB of disk, and 64 GB of memory plus swap.

1. Get the sources: `repo init` for LineageOS 24.0, then the local manifests from
   [HenriVSL/android_manifest](https://github.com/HenriVSL/android_manifest) and
   [HenriVSL/lieppos-infx](https://github.com/HenriVSL/lieppos-infx). Or use
   `manifests/WP60-20261230.xml` for the exact versions.
2. Clone this repo to `device/oukitel/WP60`, and `lieppos-infx` next to the Android tree.
3. Prepare the tree:

       device/oukitel/WP60/tools/prepare-tree.sh gapps      # or vanilla

4. Extract the stock files. They are not in any repo: download Oukitel's V14
   package yourself.

       m simg2img lpdump unpack_bootimg
       device/oukitel/WP60/tools/extract-factory-images.sh OUKITEL_WP60_EEA_V14_202611061846-003.zip

5. Optional, for the camera fixes: unpack the stock `vendor.img` and run

       device/oukitel/WP60/tools/make-camera-fixes.py <unpacked vendor dir>

6. Put your own signing keys in `vendor/lineage-priv/keys`, then:

       export LIEPPOS_FLAVOR=gapps                          # or vanilla
       source build/envsetup.sh
       lunch lineage_WP60 cp2a userdebug
       m superimage

The result is `out/target/product/WP60/super.img`. The install scripts also need the
three stock `vbmeta` files with verification turned off (flags 3 at offset 120).

## Credits

LineageOS, Project Infinity X, MindTheGapps, and the people behind the community
MediaTek ImsService and RevampedFMRadio. The flavor setup (with or without Google
apps), some patches and build tools come from
[LieppOS](https://github.com/LieppOS/android_vendor_lieppos), which is why
`lieppos` appears in some names here.
