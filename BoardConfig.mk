#
# Oukitel WP60 (MediaTek MT6855, Dimensity 7020 family), eMMC, virtual A/B.
#
# Approach (from the Ulefone Armor 29 port): build only system, system_ext and
# product. vendor, vendor_dlkm and odm_dlkm are the unchanged stock V14 images,
# packed into super as prebuilts. boot, vendor_boot, dtbo and vbmeta* stay stock
# on the phone: the boot images this tree describes are never flashed, they only
# have to be valid for the build.
#
# Stock facts (V14, OUKITEL_WP60_EEA_V14_20261106) are in ~/OukitelWP60/REPORT.md.
#

DEVICE_PATH := device/oukitel/WP60
# Stock payload extracted by tools/extract-factory-images.sh (gitignored there).
WP60_FACTORY := vendor/oukitel/WP60/factory

# -------------------------------------------------
# Architecture: Cortex-A78 + Cortex-A55, 64-bit with a 32-bit secondary ABI
# (the stock vendor runs 32-bit services).
# -------------------------------------------------
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a76

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-2a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a55

TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_HEADER_ARCH := arm64

# -------------------------------------------------
# Platform
# -------------------------------------------------
TARGET_BOARD_PLATFORM := mt6855
TARGET_BOOTLOADER_BOARD_NAME := mt6855
TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true

TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_PRODUCT := product
TARGET_COPY_OUT_SYSTEM_EXT := system_ext
TARGET_COPY_OUT_VENDOR_DLKM := vendor_dlkm
TARGET_COPY_OUT_ODM_DLKM := odm_dlkm

# -------------------------------------------------
# Kernel: Google's prebuilt GKI 5.10.252-android12-9 from stock V14.
# There is no system_dlkm on this android12-5.10 device.
# -------------------------------------------------
TARGET_PREBUILT_KERNEL := $(WP60_FACTORY)/kernel
BOARD_KERNEL_IMAGE_NAME := Image.gz
BOARD_USES_GENERIC_KERNEL_IMAGE := true

# Boot image v4, values from unpack_bootimg on the stock V14 boot/vendor_boot.
BOARD_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_PAGESIZE := 4096
BOARD_KERNEL_BASE := 0x00000000
BOARD_KERNEL_OFFSET := 0x40000000
BOARD_RAMDISK_OFFSET := 0x66f00000
BOARD_KERNEL_TAGS_OFFSET := 0x47c80000
BOARD_DTB_OFFSET := 0x47c80000
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_MKBOOTIMG_ARGS += --pagesize $(BOARD_KERNEL_PAGESIZE)
BOARD_MKBOOTIMG_ARGS += --kernel_offset $(BOARD_KERNEL_OFFSET)
BOARD_MKBOOTIMG_ARGS += --ramdisk_offset $(BOARD_RAMDISK_OFFSET)
BOARD_MKBOOTIMG_ARGS += --tags_offset $(BOARD_KERNEL_TAGS_OFFSET)
BOARD_MKBOOTIMG_ARGS += --dtb_offset $(BOARD_DTB_OFFSET)
BOARD_MKBOOTIMG_ARGS += --vendor_cmdline "bootopt=64S3,32N2,64N2"

BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_PREBUILT_DTBIMAGE_DIR := $(WP60_FACTORY)/dtb
BOARD_PREBUILT_DTBOIMAGE := $(WP60_FACTORY)/dtbo.img

# Stock: no init_boot (the boot ramdisk lives in boot.img) and the recovery
# lives in the single vendor_boot ramdisk, together with the first-stage modules.
BOARD_USES_RECOVERY_AS_BOOT :=
BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true
BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT := true
BOARD_MOVE_GSI_AVB_KEYS_TO_VENDOR_BOOT := true
BOARD_RAMDISK_USE_LZ4 := true

# -------------------------------------------------
# Partitions (MT6855_Android_scatter.txt, V14)
# -------------------------------------------------
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += \
    boot \
    vendor_boot \
    dtbo \
    vbmeta \
    vbmeta_system \
    vbmeta_vendor \
    system \
    system_ext \
    product \
    vendor \
    vendor_dlkm \
    odm_dlkm

BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_DTBOIMG_PARTITION_SIZE := 8388608
BOARD_FLASH_BLOCK_SIZE := 262144

BOARD_USES_METADATA_PARTITION := true
BOARD_SUPPRESS_SECURE_ERASE := true

# The stock first-stage fstab (in the stock vendor_boot, which we keep) mounts
# every logical partition as ext4, so ours must be ext4 too.
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDOR_DLKMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_ODM_DLKMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_EXT4_SHARE_DUP_BLOCKS := true

# super: 12 GiB; the stock group maximum leaves 2 MiB for metadata (lpdump V14).
BOARD_SUPER_PARTITION_SIZE := 12884901888
BOARD_SUPER_PARTITION_GROUPS := main
BOARD_MAIN_SIZE := 12882804736
BOARD_MAIN_PARTITION_LIST := \
    system \
    system_ext \
    product \
    vendor \
    vendor_dlkm \
    odm_dlkm
BOARD_BUILD_SUPER_IMAGE_BY_DEFAULT := true

# Unchanged stock V14 images (raw ext4, slot a of the stock super).
BOARD_PREBUILT_VENDORIMAGE := $(WP60_FACTORY)/vendor.img
BOARD_PREBUILT_VENDOR_DLKMIMAGE := $(WP60_FACTORY)/vendor_dlkm.img
BOARD_PREBUILT_ODM_DLKMIMAGE := $(WP60_FACTORY)/odm_dlkm.img

TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery.fstab

# -------------------------------------------------
# AVB: off. The phone keeps the stock vbmeta* with verification disabled
# (flags 3); no image in super carries an AVB footer, as on a GSI install.
# -------------------------------------------------
BOARD_AVB_ENABLE := false

# -------------------------------------------------
# Display: 720x1560, ro.sf.lcd_density=320 (stock vendor)
# -------------------------------------------------
TARGET_SCREEN_WIDTH := 720
TARGET_SCREEN_HEIGHT := 1560

# -------------------------------------------------
# SELinux: platform-side additions only; the vendor policy is the stock one.
# -------------------------------------------------
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/system_ext/private

# -------------------------------------------------
# VINTF
# -------------------------------------------------
# The stock vendor (target-level 6) defines its own manifest. These are build
# inputs for the (unused) built vendor and for the build-time VINTF check: the
# stock vendor manifest, copied verbatim by tools/extract-factory-images.sh.
DEVICE_MANIFEST_FILE := $(WP60_FACTORY)/vintf/manifest.xml

include vendor/lineage/config/BoardConfigLineage.mk
