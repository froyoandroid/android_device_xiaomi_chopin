#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/chopin

# Inherit from mt6893-common
include device/xiaomi/mt6893-common/BoardConfigCommon.mk

# Bootloader (Build.BOARD / ro.product.board, matches stock sku props)
TARGET_BOOTLOADER_BOARD_NAME := chopin

# Kernel: prebuilt GKI 6.12 from device/xiaomi/chopin-kernels, boot header v4.
# The kernel, dtb, dtbo and modules are copied in from the kernel dist; that
# repo only tracks the module load lists.
KERNEL_PATH := $(DEVICE_PATH)-kernels
TARGET_KERNEL_DIR := $(KERNEL_PATH)/6.12
TARGET_FORCE_PREBUILT_KERNEL := true
TARGET_KERNEL_SOURCE := $(TARGET_KERNEL_DIR)
TARGET_PREBUILT_KERNEL := $(TARGET_KERNEL_DIR)/$(BOARD_KERNEL_IMAGE_NAME)
TARGET_PREBUILT_KERNEL_HEADERS := $(TARGET_KERNEL_DIR)/kernel-uapi-headers.tar.gz
BOARD_USES_GENERIC_KERNEL_IMAGE := true
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_PREBUILT_DTBIMAGE_DIR := $(TARGET_KERNEL_DIR)
BOARD_PREBUILT_DTBOIMAGE := $(TARGET_KERNEL_DIR)/dtbo.img

# Stock chopin LK loads vendor_boot for header v3/v4 and takes its page size
# as 4096. LK reads bootopt from the vendor_boot cmdline.
BOARD_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_PAGESIZE := 4096
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_MKBOOTIMG_ARGS := \
    --header_version $(BOARD_BOOT_HEADER_VERSION) \
    --kernel_offset $(BOARD_KERNEL_OFFSET) \
    --ramdisk_offset $(BOARD_RAMDISK_OFFSET) \
    --tags_offset $(BOARD_KERNEL_TAGS_OFFSET) \
    --dtb_offset $(BOARD_DTB_OFFSET)

BOARD_KERNEL_CMDLINE += sysctl.kernel.sched_pelt_multiplier=4
BOARD_KERNEL_CMDLINE += androidboot.bootdevice=11270000.ufshci
BOARD_KERNEL_CMDLINE += mem_sleep_default=s2idle

# Lists may carry comments: keep only the module names.
BOARD_SYSTEM_KERNEL_MODULES_LOAD := $(filter %.ko,$(shell cat $(TARGET_KERNEL_DIR)/system_dlkm.modules.load))
BOARD_VENDOR_KERNEL_MODULES_LOAD := $(filter %.ko,$(shell cat $(TARGET_KERNEL_DIR)/vendor_dlkm.modules.load))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(filter %.ko,$(shell cat $(TARGET_KERNEL_DIR)/vendor_ramdisk.modules.load))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := $(filter %.ko,$(shell cat $(TARGET_KERNEL_DIR)/vendor_ramdisk.modules.load.recovery))

# irq_monitor is only built by the userdebug and eng kernel configs.
ifeq ($(TARGET_BUILD_VARIANT),user)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(filter-out irq_monitor.ko,$(BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := $(filter-out irq_monitor.ko,$(BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD))
endif
BOARD_RECOVERY_KERNEL_MODULES_LOAD :=
BOOT_KERNEL_MODULES :=
RECOVERY_KERNEL_MODULES :=
BOARD_SYSTEM_KERNEL_MODULES := $(addprefix $(TARGET_KERNEL_DIR)/,$(BOARD_SYSTEM_KERNEL_MODULES_LOAD))
BOARD_VENDOR_KERNEL_MODULES := $(addprefix $(TARGET_KERNEL_DIR)/,$(BOARD_VENDOR_KERNEL_MODULES_LOAD))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES := $(addprefix $(TARGET_KERNEL_DIR)/,$(sort $(BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD) $(BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD)))

# Partitions (chopin GPT: vendor_boot_a/b 64 MiB)
AB_OTA_PARTITIONS += dtbo system_dlkm vendor_boot vendor_dlkm
BOARD_FLASH_BLOCK_SIZE := 262144 # (BOARD_KERNEL_PAGESIZE * 64)
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_MEDIATEK_DYNAMIC_PARTITIONS_PARTITION_LIST += system_dlkm vendor_dlkm
BOARD_SYSTEM_DLKMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDOR_DLKMIMAGE_FILE_SYSTEM_TYPE := ext4
TARGET_COPY_OUT_SYSTEM_DLKM := system_dlkm
TARGET_COPY_OUT_VENDOR_DLKM := vendor_dlkm

# Recovery lives in vendor_boot
BOARD_USES_RECOVERY_AS_BOOT :=
BOARD_INCLUDE_RECOVERY_DTBO :=
BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT := true
BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true

# Verified Boot
BOARD_AVB_VBMETA_VENDOR := vendor vendor_dlkm
# Temporary for bring-up: flags 3 also disables verification, so boot and
# vendor_boot can be swapped without a matching vbmeta. Remove before release.
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3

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
