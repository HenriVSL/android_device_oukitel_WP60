#
# Oukitel WP60 (MediaTek MT6855)
#
# Everything here lands in system, system_ext or product: the vendor partition
# is the stock V14 image (BoardConfig.mk), so vendor-side packages would never
# reach the phone and are deliberately not listed.
#

DEVICE_PATH := device/oukitel/WP60

# A/B
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/compression.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_BUILD_VENDOR_DLKM_IMAGE := true
PRODUCT_BUILD_ODM_DLKM_IMAGE := true

PRODUCT_SOONG_NAMESPACES += \
    $(DEVICE_PATH)

# Stock vendor: launched with the Android 12 vendor API (ro.board.first_api_level=31,
# VNDK 31, VINTF target-level 6). The system must carry the VNDK v31 APEX
# (com.android.vndk.v31) for the vendor's ELF dependencies.
PRODUCT_SHIPPING_API_LEVEL := 31
PRODUCT_EXTRA_VNDK_VERSIONS := 31

# Android 17 framework compatibility contract for the preserved stock V14
# vendor. The stock vendor/odm manifests declare 73 HIDL instances (MediaTek
# HALs plus the extra android.hardware.radio@1.6 slots) that no AOSP framework
# matrix lists; this file adds exactly those. Validated with checkvintf
# --check-compat against the stock vendor + kernel config: COMPATIBLE.
DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE += \
    $(DEVICE_PATH)/vintf/framework_compatibility_matrix.xml

# The stock vendor still uses HIDL; the minimal product does not install the
# legacy HIDL runtime services by itself (Armor 29 lesson).
PRODUCT_PACKAGES += \
    hwservicemanager \
    android.hidl.allocator@1.0-service \
    android.hidl.memory@1.0-impl \
    vndservicemanager

# Hardware features the framework should advertise (the vendor's own
# /vendor/etc/permissions list stays in place; these are system-side extras).
PRODUCT_PACKAGES += \
    android.hardware.telephony.ims.prebuilt.xml \
    android.software.ipsec_tunnels.prebuilt.xml

# IMS: VoLTE through the MediaTek in-modem IMS stack, with the community unified
# MediaTek ImsService (ims/README.md; same setup as on the Armor 29).
PRODUCT_PACKAGES += \
    MtkImsServiceWP60 \
    ImsFrameworkOverlayWP60 \
    ImsPhoneOverlayWP60 \
    ImsCarrierConfigOverlayWP60

# Without the stock MediaTek IMS framework the RIL's dynamic IMS switch keeps
# VoNR off (Armor 29 lesson); let Android's per-SIM switches drive the modem.
PRODUCT_PRODUCT_PROPERTIES += \
    persist.vendor.mtk_dynamic_ims_switch=0

# FM radio: RevampedFMRadio on the stock fmradio_drv_mt6631_6635 driver.
# The JNI library does not recognise the stock chip id "mt6631_6635", so the
# chip is pinned through ro.fm.chip (to be verified on hardware).
PRODUCT_PACKAGES += \
    RevampedFMRadio

PRODUCT_SYSTEM_EXT_PROPERTIES += \
    ro.fm.chip=0x6631

# Memory and CPU boost for touch and heavy graphics. The stock power HAL ignores
# Android's INTERACTION boost, and DRAM stays slow while the GPU is busy.
PRODUCT_PACKAGES += \
    wp60-boostd

# Corrected camera libraries: auto white balance in warm light, RAW for GCam.
# Made locally from the stock files by tools/make-camera-fixes.py.
ifneq ($(wildcard vendor/oukitel/WP60/camera/Android.bp),)
PRODUCT_PACKAGES += \
    wp60cam_s5khm6s_mipi_raw_tuning \
    wp60cam_gc32e1_mipi_raw_tuning \
    wp60cam_gc02m1_mipi_raw_tuning \
    wp60cam_libmtkcam_metastore

PRODUCT_COPY_FILES += \
    device/oukitel/WP60/camera/wp60-camera.rc:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/init/wp60-camera.rc
endif

# The stock wake gesture sensor fires on small shakes: check that the phone is
# really tilted up and uncovered before lift to wake turns the screen on.
PRODUCT_SYSTEM_EXT_PROPERTIES += \
    persist.sys.wake_gesture.verify=true

# Side key (keylayout/mtk-kpd.kl), set in the button settings. No action until
# the user picks one; double press needs the three 'assist double tap' patches.
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/keylayout/mtk-kpd.kl:$(TARGET_COPY_OUT_SYSTEM_EXT)/usr/keylayout/mtk-kpd.kl

DEVICE_PACKAGE_OVERLAYS += \
    $(DEVICE_PATH)/overlay-static

# Lamp of the night vision camera, for the button in the camera app.
PRODUCT_PACKAGES += \
    NightLampWP60

# Overlays
PRODUCT_PACKAGES += \
    ApertureOverlayWP60 \
    FrameworksResOverlayWP60 \
    SettingsOverlayWP60

# Silence mtk_storageproxyd's endless Trustonic retries (stock vendor sets both
# Trustonic and TrustKernel; only TrustKernel exists). Armor 29 lesson.
PRODUCT_PRODUCT_PROPERTIES += \
    log.tag.mtk_storageproxyd=SILENT

# Bluetooth: each profile runs only if its property is set. Stock sets these in
# system/build.prop (sap.server comes from the stock vendor). Without them
# headphones pair but never connect.
PRODUCT_PRODUCT_PROPERTIES += \
    bluetooth.profile.a2dp.source.enabled=true \
    bluetooth.profile.asha.central.enabled=true \
    bluetooth.profile.avrcp.target.enabled=true \
    bluetooth.profile.bas.client.enabled=true \
    bluetooth.profile.gatt.enabled=true \
    bluetooth.profile.hfp.ag.enabled=true \
    bluetooth.profile.hid.device.enabled=true \
    bluetooth.profile.hid.host.enabled=true \
    bluetooth.profile.map.server.enabled=true \
    bluetooth.profile.opp.enabled=true \
    bluetooth.profile.pan.nap.enabled=true \
    bluetooth.profile.pan.panu.enabled=true \
    bluetooth.profile.pbap.server.enabled=true

# Bluetooth music: the stock output library only knows MediaTek's sessions
# (bt_audio/README.md).
PRODUCT_PACKAGES += \
    audio.bluetooth.wp60

PRODUCT_COPY_FILES += \
    device/oukitel/WP60/bt_audio/wp60-btaudio.rc:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/init/wp60-btaudio.rc

# Brighter torch, off by default (torch/README.md).
PRODUCT_PACKAGES += \
    TorchWP60

PRODUCT_COPY_FILES += \
    device/oukitel/WP60/torch/wp60-torch.rc:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/init/wp60-torch.rc
