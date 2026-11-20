#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# MIUI Camera by default (device.mk). Set TARGET_SHIPS_MIUICAMERA := false
# here, before device.mk, to fall back to Aperture.

# Inherit from device makefile.
$(call inherit-product, device/xiaomi/chopin/device.mk)

# GApps size: Evolution X mini set (vendor/gms/gms_mini.mk). Must be set
# before common_full_phone.mk, which picks the gms makefile.
TARGET_USES_MINI_GAPPS := true

# Inherit LineageOS product
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

# Mini GApps drops Google Photos, and common_mobile.mk adds Glimpse only
# for WITH_GMS=false, so ship Glimpse as the gallery.
ifeq ($(TARGET_USES_MINI_GAPPS),true)
PRODUCT_PACKAGES += \
    Glimpse
endif

# GApps: Evolution X ships its own vendor/gms (WITH_GMS=true). mt6893.mk
# switches system/system_ext/product to erofs for these builds.


PRODUCT_NAME := lineage_chopin
PRODUCT_DEVICE := chopin
PRODUCT_MANUFACTURER := Xiaomi
PRODUCT_BRAND := POCO
# Marketing name, LOS convention (stock keeps the code in ro.product.model and
# shows ro.product.marketname instead, but LOS UI/USB/BT all read ro.product.model).
# The per-SKU code models stay intact at vendor level via the runtime sku import.
PRODUCT_MODEL := POCO X3 GT

PRODUCT_CHARACTERISTICS := nosdcard

PRODUCT_BUILD_PROP_OVERRIDES += \
    DeviceProduct=chopin \
    SystemName=chopin

# BuildFingerprint is a list entry, so an inheriting product cannot replace
# it (inherited values are appended and the last assignment wins when the
# list is evaluated). Guard it so lineage_chopin_rn10pro can set the stock
# CN Redmi fingerprint instead.
ifneq ($(TARGET_PRODUCT),lineage_chopin_rn10pro)
PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildFingerprint=POCO/chopin_global/chopin:12/SP1A.210812.016/V14.0.6.0.TKPMIXM:user/release-keys
endif

# Private release keys (FIRENZA), never in git. vendor/lineage/config
# includes vendor/lineage-priv/keys/keys.mk when present; it sets the default
# cert, APEX/APK overrides and the Bluetooth sepolicy certs. Without it:
# AOSP test-keys.
