#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/chopin

# Inherit from mt6893-common
include device/xiaomi/mt6893-common/BoardConfigCommon.mk

# Bootloader (Build.BOARD / ro.product.board, matches stock sku props)
TARGET_BOOTLOADER_BOARD_NAME := chopin

# Kernel (prebuilt project-hail-mary 4.19.325, see prebuilts/kernel/xiaomi/chopin)
KERNEL_PATH := prebuilts/kernel/xiaomi/chopin
TARGET_FORCE_PREBUILT_KERNEL := true
CHOPIN_KERNEL_VARIANT ?= susfs
ifeq ($(CHOPIN_KERNEL_VARIANT),nonroot)
TARGET_PREBUILT_KERNEL ?= $(KERNEL_PATH)/kernel-nonroot
ZIP_NAME := $(ZIP_NAME)-NON-ROOT
else
TARGET_PREBUILT_KERNEL ?= $(KERNEL_PATH)/kernel
ZIP_NAME := $(ZIP_NAME)-ROOT
endif
TARGET_PREBUILT_DTB := $(KERNEL_PATH)/dtb.img
BOARD_PREBUILT_DTBOIMAGE := $(KERNEL_PATH)/dtbo.img
AB_OTA_PARTITIONS += dtbo
BOARD_INCLUDE_DTB_IN_BOOTIMG :=
BOARD_MKBOOTIMG_ARGS += --dtb $(TARGET_PREBUILT_DTB)
TARGET_KERNEL_SOURCE := $(KERNEL_PATH)/kernel-headers

# Display
TARGET_SCREEN_DENSITY := 440

# Properties
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/product.prop
ifeq ($(TARGET_PRODUCT),infinity_chopin_rn10pro)
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/product_rn10pro.prop
else
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/product_sku.prop
endif

# Security Patch Level
BOOT_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)
VENDOR_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)

# Inherit the proprietary files
include vendor/xiaomi/chopin/BoardConfigVendor.mk
-include vendor/xiaomi/miuicamera-chopin/BoardConfigVendor.mk
