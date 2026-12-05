#
# SPDX-FileCopyrightText: LineageOS
#
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Inherit from device makefile.
$(call inherit-product, device/xiaomi/chopin/device.mk)

# Inherit some common lineageOS stuff.
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

TARGET_BOOT_ANIMATION_RES := 1080

# Stock vendor build.prop (V14.0.6.0.TKPMIXM): ro.product.vendor.device=chopin,
# ro.product.board=chopin, manufacturer xiaomi. Brand/model as the chopin
# gki-porting tree (infinity_chopin.mk): POCO / "POCO X3 GT" (LOS convention:
# marketing name in ro.product.model).
PRODUCT_NAME := lineage_chopin
PRODUCT_DEVICE := chopin
PRODUCT_MANUFACTURER := Xiaomi
PRODUCT_BRAND := POCO
PRODUCT_MODEL := POCO X3 GT

PRODUCT_GMS_CLIENTID_BASE := android-xiaomi

# Fingerprint as the chopin gki-porting tree (stock global V14.0.6.0.TKPMIXM);
# BuildDesc derived from it (UNVERIFIED against a stock ro.build.description of
# the chopin_global vendor build).
PRODUCT_BUILD_PROP_OVERRIDES += \
    DeviceName=chopin \
    DeviceProduct=chopin \
    BuildDesc="chopin_global-user 12 SP1A.210812.016 V14.0.6.0.TKPMIXM release-keys" \
    BuildFingerprint=POCO/chopin_global/chopin:12/SP1A.210812.016/V14.0.6.0.TKPMIXM:user/release-keys
