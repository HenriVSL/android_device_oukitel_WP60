# Bluetooth music output

The stock V14 vendor has two sets of Bluetooth audio services: Android's
(`android.hardware.bluetooth.audio@2.1`) and MediaTek's
(`vendor.mediatek.hardware.bluetooth.audio@2.2`). Both keep their own sessions.
Oukitel's system uses the MediaTek one, and so does the stock output library
`/vendor/lib64/hw/audio.bluetooth.default.so`. Android's Bluetooth uses the other
one, so the output never sees a session: headphones connect, but nothing plays
(`session_type=A2DP_SOFTWARE_ENCODING_DATAPATH is not ready`).

This is Android's own output library (from
`packages/modules/Bluetooth/system/audio_bluetooth_hw`, lineage-24.0), which uses
Android's sessions. `wp60-btaudio.rc` lays it over the stock file at startup; the
vendor partition is not changed.

Changes from the original:
- only the HIDL part, because this vendor has no AIDL service;
- metadata of more than one track is copied completely;
- linked so that the VNDK 31 audio service can load it: libc++, libbase, libcutils
  and libaudioutils are static, and the session library is the stock one.
  `session/` holds its interface (from `hardware/interfaces/bluetooth/audio/utils`).
