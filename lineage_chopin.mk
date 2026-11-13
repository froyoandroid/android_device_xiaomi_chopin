#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from device makefile.
$(call inherit-product, device/xiaomi/chopin/device.mk)

# Evolution X. These must be set before common_full_phone.mk, which reads
# them with ?= / ifeq. GApps are built in from vendor/gms; pick per build:
#   WITH_GMS=false                 vanilla
#   TARGET_USES_MINI_GAPPS=true    mini   (with WITH_GMS=true)
#   TARGET_USES_PICO_GAPPS=true    pico   (with WITH_GMS=true)
WITH_GMS ?= true
EVO_BUILD_TYPE ?= Unofficial
# Columbus (Quick Tap) is tuned for Pixel back-tap sensors.
TARGET_SUPPORTS_QUICK_TAP := false

# Inherit LineageOS / Evolution X product
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)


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

# Private release keys, only when present (otherwise AOSP test-keys).
ifneq ($(wildcard vendor/lineage-priv/keys/releasekey.x509.pem),)
PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/lineage-priv/keys/releasekey
PRODUCT_EXTRA_RECOVERY_KEYS := vendor/lineage-priv/keys/releasekey
# The Bluetooth app is signed with our private "bluetooth" key (via the default
# cert dir above). On A16 the bluetooth SELinux domain is gated by
# seinfo=bluetooth (seapp_contexts), which requires the @BLUETOOTH mac_permissions
# cert to match the app's signer. That cert defaults to the AOSP test dir unless
# com.google.android.bt is built, so point it at our keys or BT breaks at runtime.
PRODUCT_MAINLINE_BLUETOOTH_SEPOLICY_DEV_CERTIFICATES := vendor/lineage-priv/keys
endif
