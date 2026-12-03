#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/chopin

# Inherit from mt6893-common
include device/xiaomi/mt6893-common/BoardConfigCommon.mk

# Bootloader (Build.BOARD / ro.product.board, matches stock sku props)
TARGET_BOOTLOADER_BOARD_NAME := chopin

# Kernel (prebuilt GKI 6.12, see prebuilts/kernel/xiaomi/chopin/6.12)
# Layout as lyriq: Image.gz in boot, SoC dtb in vendor_boot, board overlay in dtbo.
# TODO(gki): 6.12/ holds only the module load lists so far; Image.gz, dtb,
# dtbo.img, *.ko and kernel-uapi-headers.tar.gz are pending a kernel build.
KERNEL_PATH := prebuilts/kernel/xiaomi/chopin
TARGET_KERNEL_DIR := $(KERNEL_PATH)/6.12
TARGET_PREBUILT_KERNEL := $(TARGET_KERNEL_DIR)/$(BOARD_KERNEL_IMAGE_NAME)
TARGET_PREBUILT_KERNEL_HEADERS := $(TARGET_KERNEL_DIR)/kernel-uapi-headers.tar.gz
BOARD_PREBUILT_DTBIMAGE_DIR := $(TARGET_KERNEL_DIR)
BOARD_PREBUILT_DTBOIMAGE := $(TARGET_KERNEL_DIR)/dtbo.img
AB_OTA_PARTITIONS += dtbo

# Kernel modules: ACK/GKI layout (frye 2026-12-03). vendor_ramdisk = boot-critical
# (first-stage init), vendor_dlkm = other vendor modules, system_dlkm = GKI modules.
# Nothing is installed to /vendor/lib/modules.
TARGET_PROVIDES_STATIC_MODULE_LISTS := true
BOARD_KERNEL_MODULE_DIR := $(TARGET_KERNEL_DIR)

# The lists may carry TODO comment lines; keep only the .ko words (lyriq uses
# a plain cat). Comment lines therefore never name a file ending in .ko.
BOARD_SYSTEM_KERNEL_MODULES_LOAD := $(filter %.ko,$(shell cat $(TARGET_KERNEL_DIR)/system_dlkm.modules.load))
BOARD_VENDOR_KERNEL_MODULES_LOAD := $(filter %.ko,$(shell cat $(TARGET_KERNEL_DIR)/vendor_dlkm.modules.load))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(filter %.ko,$(shell cat $(TARGET_KERNEL_DIR)/vendor_ramdisk.modules.load))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := $(filter %.ko,$(shell cat $(TARGET_KERNEL_DIR)/vendor_ramdisk.modules.load.recovery))

ALL_VENDOR_RAMDISK_MODULES := $(sort $(BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD) $(BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD))
BOARD_SYSTEM_KERNEL_MODULES := $(addprefix $(BOARD_KERNEL_MODULE_DIR)/,$(BOARD_SYSTEM_KERNEL_MODULES_LOAD))
BOARD_VENDOR_KERNEL_MODULES := $(addprefix $(BOARD_KERNEL_MODULE_DIR)/,$(BOARD_VENDOR_KERNEL_MODULES_LOAD))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES := $(addprefix $(BOARD_KERNEL_MODULE_DIR)/,$(ALL_VENDOR_RAMDISK_MODULES))

# Display
TARGET_SCREEN_DENSITY := 440

# Properties
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/product.prop

# Security Patch Level
VENDOR_SECURITY_PATCH := 2023-10-01

# Inherit the proprietary files
include vendor/xiaomi/chopin/BoardConfigVendor.mk
-include vendor/xiaomi/miuicamera-chopin/BoardConfigVendor.mk
