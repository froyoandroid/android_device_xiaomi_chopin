#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# Cosmetic variant of infinity_chopin. Identical build in every way (same
# device and blobs) EXCEPT the identity props: model reads "Redmi Note 10
# Pro" instead of "POCO X3 GT" (Settings > About, USB gadget iProduct,
# Bluetooth/hotspot names -- everything that reads ro.product.model), brand
# is Redmi instead of POCO, and the fingerprint is the stock CN one instead
# of the global POCO one. "Redmi Note 10 Pro" is chopin's stock CN (chopin
# sku) marketname; brand/fingerprint match the CN MIUI odm sku props
# (V14.0.8.0.TKPCNXM reference dump). Note stock CN's system/product
# partitions are the model-agnostic shared "missi"/"miproduct" images, so
# THEIR partition brand is "Xiaomi" (ro.product.product.brand=Xiaomi etc.);
# the build system stamps one PRODUCT_BRAND on every partition, so we use
# Redmi -- the device's actual brand and stock's effective ro.product.brand
# -- everywhere rather than emulating the missi split.
#
# Build this variant with:  lunch infinity_chopin_rn10pro-user
# (the default POCO X3 GT variant stays  lunch infinity_chopin-user)
# Infinity's lunch forces TARGET_RELEASE from BUILD_ID, so the 2-part
# <product>-<variant> form is used. Don't use breakfast/brunch: Infinity's
# breakfast still lunches lineage_<device>.
# NOTE: both products target device "chopin", so they share the same
# out/target/product/chopin/ tree and produce a like-named zip -- build
# them one at a time and move/rename each zip before building the other.

# Inherit the whole standard chopin product...
$(call inherit-product, device/xiaomi/chopin/infinity_chopin.mk)

# ...then override the product name (to make a distinct lunch target) and
# the stock-CN identity props.
PRODUCT_NAME := infinity_chopin_rn10pro
PRODUCT_MODEL := Redmi Note 10 Pro
PRODUCT_BRAND := Redmi

# Stock CN chopin fingerprint (the odm sku fingerprint from the
# V14.0.8.0.TKPCNXM factory images). The inherited POCO fingerprint is
# guarded out in infinity_chopin.mk for this product; DeviceProduct and
# SystemName (ro.product.*.name = chopin) are still inherited from there.
PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildFingerprint=Redmi/chopin/chopin:12/SP1A.210812.016/V14.0.8.0.TKPCNXM:user/release-keys
