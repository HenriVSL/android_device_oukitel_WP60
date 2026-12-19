#
# Oukitel WP60 (MediaTek MT6855): LieppOS / LineageOS 24.0 product.
#
# Only system, system_ext and product are built. vendor, vendor_dlkm and odm_dlkm
# are the stock V14 images (BoardConfig.mk), and the boot chain stays stock on
# the phone.
#

DEVICE_PATH := device/oukitel/WP60

# The stock vendor sets ro.zygote=zygote64_32 and runs 32-bit services (ccci_fsd,
# the media codec services, vpud), so the system needs the 32-bit runtime too.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

$(call inherit-product, $(DEVICE_PATH)/device.mk)

ifneq ($(wildcard vendor/lieppos/config/common_full_phone.mk),)
$(call inherit-product, vendor/lieppos/config/common_full_phone.mk)
else
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)
endif

PRODUCT_NAME := lineage_WP60
PRODUCT_DEVICE := WP60
PRODUCT_BRAND := OUKITEL
PRODUCT_MANUFACTURER := OUKITEL
# Same identity as the stock build (ro.product.*). KeyMint attestation on the
# stock TrustKernel TEE is provisioned with these values.
PRODUCT_MODEL := WP60
PRODUCT_GMS_CLIENTID_BASE := android-oukitel
