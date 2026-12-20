#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#


# Audio
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/audio/audio_device.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_device.xml \
    $(LOCAL_PATH)/configs/audio/audio_param/AudioParamOptions.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_param/AudioParamOptions.xml \
    $(LOCAL_PATH)/configs/audio/audio_param/AudioParamOptions_vext.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_param/AudioParamOptions_vext.xml

# Display
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/display_port_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/displayconfig/display_port_0.xml

# NFC
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.nfc.hcef.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(PRODUCT_DEVICE)/android.hardware.nfc.hcef.xml \
    frameworks/native/data/etc/android.hardware.nfc.hce.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(PRODUCT_DEVICE)/android.hardware.nfc.hce.xml \
    frameworks/native/data/etc/android.hardware.nfc.uicc.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(PRODUCT_DEVICE)/android.hardware.nfc.uicc.xml \
    frameworks/native/data/etc/android.hardware.nfc.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(PRODUCT_DEVICE)/android.hardware.nfc.xml \
    frameworks/native/data/etc/com.android.nfc_extras.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/$(PRODUCT_DEVICE)/com.android.nfc_extras.xml

# Camera
PRODUCT_PACKAGES += \
    reiddetv2_ocl_kernel.bin

# Overlay
PRODUCT_PACKAGES += \
    FrameworksResOverlayChopin \
    LineageSDKOverlayChopin \
    SystemUIOverlayChopin

# Parts
PRODUCT_PACKAGES += \
    XiaomiParts

PRODUCT_ENFORCE_RRO_TARGETS := *

# Soong
PRODUCT_SOONG_NAMESPACES += \
    $(LOCAL_PATH)

# Sku properties
PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(LOCAL_PATH)/sku/,$(TARGET_COPY_OUT_VENDOR)/) \
    $(call find-copy-subdir-files,*,$(LOCAL_PATH)/sku_product/,$(TARGET_COPY_OUT_PRODUCT)/etc/sku/)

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

# A/B: first stage lives in vendor_boot
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/launch_with_vendor_ramdisk.mk)

PRODUCT_COPY_FILES += \
    device/xiaomi/mt6893-common/init/fstab.mt6893:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.mt6893

# Touch firmware for recovery
# The NT36672C has no flash and loads its firmware on every probe and resume. In recovery
# /vendor is not mounted, so the loader falls back to /lib/firmware in the vendor ramdisk.
PRODUCT_COPY_FILES += \
    vendor/xiaomi/chopin/proprietary/vendor/firmware/novatek_nt36672c_k10a_fw01.bin:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/lib/firmware/novatek_nt36672c_k10a_fw01.bin \
    vendor/xiaomi/chopin/proprietary/vendor/firmware/novatek_nt36672c_k10a_fw02.bin:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/lib/firmware/novatek_nt36672c_k10a_fw02.bin

# Recovery kernel modules
# Takes precedence over the mt6893-common list, which names the modules of a different kernel.
PRODUCT_COPY_FILES += \
    device/xiaomi/chopin-kernels/6.12/vendor_ramdisk.modules.load.recovery:$(TARGET_COPY_OUT_RECOVERY)/root/lib/modules/modules.load.recovery

# Inherit from mt6893-common
$(call inherit-product, device/xiaomi/mt6893-common/mt6893.mk)

# Inherit the proprietary files
$(call inherit-product, vendor/xiaomi/chopin/chopin-vendor.mk)
