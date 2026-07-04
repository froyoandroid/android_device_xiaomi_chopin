#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# Cosmetic variant of lineage_chopin. Identical build in every way (same
# device, blobs, brand and fingerprint) EXCEPT the human-readable model
# string, which reads "Redmi Note 10 Pro" instead of "POCO X3 GT". That
# affects Settings > About > Model / Device name, the USB gadget iProduct,
# and Bluetooth/hotspot names -- everything that reads ro.product.model.
# "Redmi Note 10 Pro" is chopin's stock CN (chopin sku) marketname.
#
# Build this variant with:  lunch lineage_chopin_rn10pro-bp4a-userdebug
# (the default POCO X3 GT variant stays  lunch lineage_chopin-bp4a-userdebug)
# A16 requires the <product>-<release>-<variant> form; the 2-part legacy
# combo is rejected. `breakfast chopin` still selects the default product.
# NOTE: both products target device "chopin", so they share the same
# out/target/product/chopin/ tree and produce a like-named zip -- build
# them one at a time and move/rename each zip before building the other.

# Inherit the whole standard chopin product...
$(call inherit-product, device/xiaomi/chopin/lineage_chopin.mk)

# ...then override only the product name (to make a distinct lunch target)
# and the display model string.
PRODUCT_NAME := lineage_chopin_rn10pro
PRODUCT_MODEL := Redmi Note 10 Pro
