#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#


# Audio
# audio_device.xml: MTK audio HAL card name and mixer paths, stock V14.0.6.0
# base (chopin docs/2026-12-03-audio-hal-config-6.12.md).
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/audio/audio_device.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_device.xml

# Display
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/display_id_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/displayconfig/display_id_0.xml

# Touch firmware for recovery (GKI 6.12, Hark decision 2026-12-03).
# nt36672c_spi loads from vendor_ramdisk in recovery, where /vendor is not
# mounted, and the NT36672C has no flash: it downloads this FW on every probe
# and resume. The 6.12 firmware loader also searches /lib/firmware after
# firmware_class.path (kernel-6.12 drivers/base/firmware_loader/main.c fw_path).
# Names: novatek,fw-name in chopin-touch.dtsi (cfg_0 panel 36, cfg_1 panel 42).
PRODUCT_COPY_FILES += \
    vendor/xiaomi/chopin/proprietary/vendor/firmware/novatek_nt36672c_k10a_fw01.bin:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/lib/firmware/novatek_nt36672c_k10a_fw01.bin \
    vendor/xiaomi/chopin/proprietary/vendor/firmware/novatek_nt36672c_k10a_fw02.bin:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/lib/firmware/novatek_nt36672c_k10a_fw02.bin

# NFC
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.nfc.hcef.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(PRODUCT_DEVICE)/android.hardware.nfc.hcef.xml \
    frameworks/native/data/etc/android.hardware.nfc.hce.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(PRODUCT_DEVICE)/android.hardware.nfc.hce.xml \
    frameworks/native/data/etc/android.hardware.nfc.uicc.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(PRODUCT_DEVICE)/android.hardware.nfc.uicc.xml \
    frameworks/native/data/etc/android.hardware.nfc.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(PRODUCT_DEVICE)/android.hardware.nfc.xml \
    frameworks/native/data/etc/com.android.nfc_extras.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(PRODUCT_DEVICE)/com.android.nfc_extras.xml

# Overlay
PRODUCT_PACKAGES += \
    FrameworksResOverlayChopin \
    SystemUIOverlayChopin \

PRODUCT_ENFORCE_RRO_TARGETS := *

# Soong
PRODUCT_SOONG_NAMESPACES += \
    $(LOCAL_PATH)

# Sku properties
PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(LOCAL_PATH)/sku/,$(TARGET_COPY_OUT_VENDOR)/)

# Rootdir
PRODUCT_PACKAGES += \
    init.project.rc

# MIUI Camera (vendor/xiaomi/miuicamera-chopin). Set to false for Aperture.
# Face unlock (crDroid FaceUnlock / Paranoid Sense, front camera)
TARGET_FACE_UNLOCK_SUPPORTED := true

TARGET_SHIPS_MIUICAMERA ?= true
ifeq ($(TARGET_SHIPS_MIUICAMERA),true)
$(call inherit-product, vendor/xiaomi/miuicamera-chopin/miuicamera.mk)
endif

# Inherit from mt6893-common
$(call inherit-product, device/xiaomi/mt6893-common/mt6893.mk)

# Inherit the proprietary files
$(call inherit-product, vendor/xiaomi/chopin/chopin-vendor.mk)
