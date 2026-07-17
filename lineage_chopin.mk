#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from device makefile.
$(call inherit-product, device/xiaomi/chopin/device.mk)

# Inherit LineageOS product
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

# Built-in GApps (MindTheGapps, vendor/gapps @ baklava). Baked in because on a
# user build + Virtual A/B, recovery-sideloaded GApps neither prompt past
# signature verification nor persist to /product. rn10pro inherits this too.
$(call inherit-product, vendor/gapps/arm64/arm64-vendor.mk)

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

PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/lineage-priv/keys/releasekey
PRODUCT_EXTRA_RECOVERY_KEYS := vendor/lineage-priv/keys/releasekey
# The Bluetooth app is signed with our private "bluetooth" key (via the default
# cert dir above). On A16 the bluetooth SELinux domain is gated by
# seinfo=bluetooth (seapp_contexts), which requires the @BLUETOOTH mac_permissions
# cert to match the app's signer. That cert defaults to the AOSP test dir unless
# com.google.android.bt is built, so point it at our keys or BT breaks at runtime.
PRODUCT_MAINLINE_BLUETOOTH_SEPOLICY_DEV_CERTIFICATES := vendor/lineage-priv/keys
