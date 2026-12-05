#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# MIUI Camera by default (device.mk). Set TARGET_SHIPS_MIUICAMERA := false
# here, before device.mk, to fall back to Aperture.

# Inherit from device makefile.
$(call inherit-product, device/xiaomi/chopin/device.mk)

# Inherit Project Infinity X product
$(call inherit-product, vendor/infinity/config/common_full_phone.mk)

# GApps: Infinity X ships Pixel GMS from vendor/pixel/gms when
# WITH_GAPPS=true (vendor/infinity/config/common.mk). Set explicitly here so
# it is already defined when mt6893.mk (inherited first, via device.mk) picks
# erofs for GApps builds. ?= keeps it overridable: a vanilla build is
# WITH_GAPPS=false in the environment (zip name then says VANILLA).
WITH_GAPPS ?= true

# Infinity X flags
INFINITY_MAINTAINER := FIRENZA
# No Columbus (quick tap) sensor model on chopin.
TARGET_SUPPORTS_QUICK_TAP := false

# Settings > About SoC/camera strings (ro.infinity.soc/camera) are in
# product.prop: values with spaces can't go through PRODUCT_*_PROPERTIES.

PRODUCT_NAME := infinity_chopin
PRODUCT_DEVICE := chopin
PRODUCT_MANUFACTURER := Xiaomi
PRODUCT_BRAND := POCO
# Marketing name, LOS convention (stock keeps the code in ro.product.model and
# shows ro.product.marketname instead, but LOS UI/USB/BT all read ro.product.model).
# The per-SKU code models stay intact at vendor level via the runtime sku import.
PRODUCT_MODEL := POCO X3 GT

PRODUCT_CHARACTERISTICS := nosdcard

# BuildFingerprint/BuildDesc/DeviceProduct/SystemName are list entries, so an
# inheriting product cannot replace them cleanly if already set. Guard global
# values so infinity_chopin_rn10pro sets the stock CN Redmi identity instead.
ifneq ($(TARGET_PRODUCT),infinity_chopin_rn10pro)
PRODUCT_BUILD_PROP_OVERRIDES += \
    DeviceProduct=chopin_global \
    SystemName=chopin_global \
    BuildDesc="chopin_global-user 12 SP1A.210812.016 V14.0.6.0.TKPMIXM release-keys" \
    BuildFingerprint=POCO/chopin_global/chopin:12/SP1A.210812.016/V14.0.6.0.TKPMIXM:user/release-keys
endif

# Private release keys (FIRENZA), never in git. vendor/infinity/config
# includes vendor/infinity-priv/keys/keys.mk when present; it sets the default
# cert, APEX/APK overrides and the Bluetooth sepolicy certs. Without it:
# AOSP test-keys.
