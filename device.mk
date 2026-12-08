#
# Copyright (C) The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/chopin

# Enforce generic ramdisk allow list
$(call inherit-product, $(SRC_TARGET_DIR)/product/generic_ramdisk.mk)

# Project ID Quota
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# Device uses high-density artwork where available
PRODUCT_AAPT_CONFIG := normal
PRODUCT_AAPT_PREF_CONFIG := xxhdpi

# A/B
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/launch_with_vendor_ramdisk.mk)
AB_OTA_POSTINSTALL_CONFIG += \
    RUN_POSTINSTALL_system=true \
    POSTINSTALL_PATH_system=system/bin/otapreopt_script \
    FILESYSTEM_TYPE_system=ext4 \
    POSTINSTALL_OPTIONAL_system=true

AB_OTA_POSTINSTALL_CONFIG += \
    RUN_POSTINSTALL_vendor=true \
    POSTINSTALL_PATH_vendor=bin/checkpoint_gc \
    FILESYSTEM_TYPE_vendor=ext4 \
    POSTINSTALL_OPTIONAL_vendor=true

PRODUCT_PACKAGES += \
    checkpoint_gc \
    otapreopt_script

PRODUCT_PACKAGES += \
    update_engine \
    update_engine_sideload \
    update_verifier

# Audio
$(call soong_config_set_bool,android_hardware_audio,skip_speaker_layout_channel_mask_field,true)
PRODUCT_PACKAGES += \
    audio.primary.default \
    audio.bluetooth.default \
    audio_policy.stub \
    audio.r_submix.default \
    audio.usb.default

# AIDL effect libraries for audio_effects_config.xml
PRODUCT_PACKAGES += \
    libaecsw \
    libagc1sw \
    libagc2sw \
    libbassboostsw \
    libbundleaidl \
    libdownmixaidl \
    libdynamicsprocessingaidl \
    libequalizersw \
    libextensioneffect \
    libhapticgeneratoraidl \
    libloudnessenhanceraidl \
    libnssw \
    libpreprocessingaidl \
    libpresetreverbsw \
    libreverbaidl \
    libspatializersw \
    libvirtualizersw \
    libvisualizeraidl \
    libvolumesw

PRODUCT_PACKAGES += \
    libopus.vendor \
    audioclient-types-aidl-cpp.vendor

# CS35L41 factory speaker calibration helper (audio/cs35l41-cal, frye Q-A3-1 2026-12-07): writes the
# persist cs35l41_cal.bin values into the wm_adsp Protection controls after the HAL preload.
PRODUCT_PACKAGES += \
    cs35l41-cal

# Elliptic ultrasound proximity on the AIDL audio HAL (audio/ultrasound-ctl, frye Q-X1d-1 = (a) 2026-12-08):
# source libnotifyaudiohal for the stock sensors.elliptic@2.0 sub-HAL + the SCP ultrasound engine controller.
PRODUCT_PACKAGES += \
    libnotifyaudiohal \
    ultrasound-ctl \
    ultrasound_ctl.xml

# audio_device.xml: chopin mixer paths for the 6.6 card (stock V14.0.6.0 base, P4-2b, frye Q-A2 2026-12-06);
# listed before the inherit of lyriq-chopin-vendor.mk, so it wins over lyriq's copy (first PRODUCT_COPY_FILES
# pair per destination is kept).
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/audio/audio_device.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_device.xml \
    $(LOCAL_PATH)/configs/audio/audio_effects_config.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_effects_config.xml \
    $(LOCAL_PATH)/configs/audio/audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_configuration.xml \
    $(LOCAL_PATH)/configs/audio/audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_configuration_a2dp_offload_disabled.xml \
    $(LOCAL_PATH)/configs/audio/audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_configuration_a2dp_offload_disabled_cg_enabled.xml \
    $(LOCAL_PATH)/configs/audio/audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_configuration_a2dp_offload_enable_cg_enable_cts.xml \
    $(LOCAL_PATH)/configs/audio/bluetooth_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/bluetooth_audio_policy_configuration.xml \
    $(LOCAL_PATH)/configs/audio/usb_audio_accessory_only_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/usb_audio_accessory_only_policy_configuration.xml \
    $(LOCAL_PATH)/configs/audio/le_audio_codec_capabilities.xml:$(TARGET_COPY_OUT_VENDOR)/etc/le_audio_codec_capabilities.xml

# audio_param options (P4-2c, frye Q-U2 2026-12-06): devtree-owned merge = chopin stock AudioParamOptions(_vext).xml
# (MTK_AUDIO_SPEAKER_PATH=smartpa_cirrus_cs35l41, MTK_AUDIO_NUMBER_OF_MIC=2) + the lyriq-HAL-only keys. The rest of
# the chopin audio_param set comes from vendor/xiaomi/chopin (chopin-proprietary-files.txt); lyriq-only types stay in
# lyriq-chopin. No other PRODUCT_COPY_FILES pair writes these two destinations.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/audio/audio_param/AudioParamOptions.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_param/AudioParamOptions.xml \
    $(LOCAL_PATH)/configs/audio/audio_param/AudioParamOptions_vext.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_param/AudioParamOptions_vext.xml

PRODUCT_COPY_FILES += \
    frameworks/av/services/audiopolicy/config/audio_policy_volumes.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_volumes.xml \
    frameworks/av/services/audiopolicy/config/default_volume_tables.xml:$(TARGET_COPY_OUT_VENDOR)/etc/default_volume_tables.xml \
    frameworks/av/services/audiopolicy/config/r_submix_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/r_submix_audio_policy_configuration.xml

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.audio.low_latency.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.audio.low_latency.xml \
    frameworks/native/data/etc/android.software.midi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.midi.xml

# Bootcontrol
PRODUCT_PACKAGES += \
    com.android.hardware.boot \
    android.hardware.boot-service.default_recovery

# Bluetooth
PRODUCT_PACKAGES += \
    android.hardware.bluetooth-service.mediatek

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.bluetooth.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth.xml

# Camera
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.camera.flash-autofocus.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.flash-autofocus.xml \
    frameworks/native/data/etc/android.hardware.camera.front.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.front.xml \
    frameworks/native/data/etc/android.hardware.camera.full.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.full.xml \
    frameworks/native/data/etc/android.hardware.camera.raw.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.raw.xml

# Camera HAL VINTF: stock HIDL provider@2.6 internal/0 + atms/bgservice/isphal, served by the chopin
# camerahalserver from vendor/xiaomi/chopin (frye Q-CU5, camera blob unit 2026-12-06).
PRODUCT_PACKAGES += \
    manifest_chopin_camera_hidl.xml

# Chipinfo
PRODUCT_PACKAGES += \
    chipinfo

# Consumer IR
# AIDL example service: hw_get_module("consumerir") -> stock consumerir.common.so
# (ro.hardware.consumerir=common, vendor.prop) on /dev/irtx (Xiaomi mtk_irtx_pwm).
PRODUCT_PACKAGES += \
    android.hardware.ir-service.example

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.consumerir.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.consumerir.xml

# Dalvik
PRODUCT_PROPERTY_OVERRIDES += \
    dalvik.vm.heapstartsize=24m \
    dalvik.vm.heapgrowthlimit=256m \
    dalvik.vm.heapsize=512m \
    dalvik.vm.heaptargetutilization=0.46 \
    dalvik.vm.heapminfree=8m \
    dalvik.vm.heapmaxfree=48m

# DRM
PRODUCT_PACKAGES += \
    android.hardware.drm-service.clearkey

# Fingerprint
# Stock FPC (fpc_isee) / Goodix HAL blobs come from vendor/xiaomi/chopin (chopin-proprietary-files.txt),
# TAs 7778c03f / 8888c03f from the TEE section. uinput idc/kl = stock system_a copies (sha1 in
# docs/2026-12-06-p4-fingerprint-66.md section 13). Sensor type: persist.vendor.fingerprint.type (vendor.prop).
# HAL service: AIDL wrapper android.hardware.biometrics.fingerprint-service.xiaomi in fingerprint/
# (copied from froyoandroid/android_hardware_xiaomi lyriq-6.6 948c66e, see fingerprint/README.md;
# frye decision Q-P41-1 = (c), 2026-12-06). Its rc and VINTF fragment come with the module.
PRODUCT_PACKAGES += \
    android.hardware.biometrics.fingerprint-service.xiaomi

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.fingerprint.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.fingerprint.xml \
    $(LOCAL_PATH)/configs/idc/uinput-fpc.idc:$(TARGET_COPY_OUT_VENDOR)/usr/idc/uinput-fpc.idc \
    $(LOCAL_PATH)/configs/idc/uinput-goodix.idc:$(TARGET_COPY_OUT_VENDOR)/usr/idc/uinput-goodix.idc \
    $(LOCAL_PATH)/configs/keylayout/uinput-fpc.kl:$(TARGET_COPY_OUT_VENDOR)/usr/keylayout/uinput-fpc.kl \
    $(LOCAL_PATH)/configs/keylayout/uinput-goodix.kl:$(TARGET_COPY_OUT_VENDOR)/usr/keylayout/uinput-goodix.kl

# GNSS
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.location.gps.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.location.gps.xml

# Display config: stock product/etc/displayconfig/display_id_0.xml brightness-nits map (1 nit .. 470 nits) with the
# first point at 0.0 (gki-porting 8bcff96: Android 16 constrainNitsAndBacklightArrays rejects a first point above
# the backlight minimum; stock 0.005376344 > config_screenBrightnessSettingMinimumFloat 0.00537634). frye Q-DU7.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/display_id_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/displayconfig/display_id_0.xml

# Graphics
PRODUCT_PACKAGES += \
    android.hardware.memtrack-service.mediatek

PRODUCT_PACKAGES += \
    ANGLE

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.opengles.aep.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.opengles.aep.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.jazzhand.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.touchscreen.multitouch.jazzhand.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.distinct.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.touchscreen.multitouch.distinct.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.touchscreen.multitouch.xml \
    frameworks/native/data/etc/android.hardware.vulkan.compute-0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.vulkan.compute.xml \
    frameworks/native/data/etc/android.hardware.vulkan.level-1.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.vulkan.level.xml \
    frameworks/native/data/etc/android.hardware.vulkan.version-1_3.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.vulkan.version.xml \
    frameworks/native/data/etc/android.software.vulkan.deqp.level-2023-03-01.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.vulkan.deqp.level.xml \
    frameworks/native/data/etc/android.software.opengles.deqp.level-2023-03-01.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.opengles.deqp.level.xml

# Init
PRODUCT_PACKAGES += \
    fstab.mt6893 \
    init.connectivity.rc \
    init.connectivity.common.rc \
    init_conninfra.rc \
    init.recovery.mt6893.rc \
    init.modem.rc \
    init.mt6893.usb.rc \
    init.mt6893.rc \
    init.mtkgki.rc \
    init.project.rc \
    init.sensor_2_0.rc \
    ueventd.mt6893.rc \
    init.zram.rc

PRODUCT_COPY_FILES += \
    hardware/google/pixel/mm/fstab.zram.40p:$(TARGET_COPY_OUT_VENDOR)/etc/fstab.zram

PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/init/fstab.mt6893:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.mt6893

# Health
PRODUCT_PACKAGES += \
    android.hardware.health-service.example \
    android.hardware.health-service.example_recovery

# Lineage Health: charging control through battery/input_suspend (6.6 battery psy has no
# charging_enabled). Suspending the input runs the device from the battery, so no bypass mode.
$(call soong_config_set_bool,lineage_health,charging_control_supports_bypass,false)
PRODUCT_PACKAGES += \
    vendor.lineage.health-service.default

# Gatekeeper (chopin Microtrust: HIDL impl loads gatekeeper.beanpod.so)
PRODUCT_PACKAGES += \
    android.hardware.gatekeeper@1.0-impl \
    android.hardware.gatekeeper@1.0-service

# Keymaster: android.hardware.keymaster@4.0-service.beanpod is a chopin blob
# (chopin-proprietary-files.txt, TEE section), installed by
# vendor/xiaomi/chopin/chopin-vendor.mk (inherited below). The lyriq Trustonic
# KeyMint support libs (libkeymint.vendor, libpuresoftkeymasterdevice.vendor)
# were removed.

# Keystore
PRODUCT_PACKAGES += \
    android.hardware.hardware_keystore.xml \
    android.system.wifi.keystore@1.0.vendor \
    libkeystore-wifi-hidl \
    libkeystore-engine-wifi-hidl

# Linker config
PRODUCT_VENDOR_LINKER_CONFIG_FRAGMENTS += \
    $(DEVICE_PATH)/configs/linker.config.json

# Media
PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(DEVICE_PATH)/configs/media,$(TARGET_COPY_OUT_VENDOR)/etc)

# NFC
# ST21NFC: AIDL android.hardware.nfc-service.st (hardware/st/nfc) on /dev/st21nfc with the
# stock confs and firmware (chopin-proprietary-files.txt). UICC secure element: the AIDL
# MediaTek android.hardware.secure_element@1.2-service-mediatek (SIM1) from the LineageOS
# lyriq vendor, installed by vendor/xiaomi/chopin, talking to the AIDL mtkfusionrild
# (frye decision 2026-12-06 17:15 WIB), so se.omapi.uicc is declared. The ST54 eSE has
# no SE HAL, so no se.omapi.ese (frye decision 2026-12-06 16:39 WIB).
PRODUCT_PACKAGES += \
    android.hardware.nfc-service.st \
    com.android.nfc_extras \
    Tag

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.nfc.hce.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.nfc.hce.xml \
    frameworks/native/data/etc/android.hardware.nfc.hcef.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.nfc.hcef.xml \
    frameworks/native/data/etc/android.hardware.nfc.uicc.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.nfc.uicc.xml \
    frameworks/native/data/etc/android.hardware.nfc.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.nfc.xml \
    frameworks/native/data/etc/android.hardware.se.omapi.uicc.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.se.omapi.uicc.xml

# Overlays
$(call inherit-product, hardware/mediatek/overlay/mssi.mk)

PRODUCT_PACKAGES += \
    CarrierConfigOverlayChopin \
    FrameworkOverlayChopin \
    SettingsOverlayChopin \
    SystemUIOverlayChopin \
    Launcher3DeviceOverlay \
    EuiccOverlayChopin

PRODUCT_PACKAGES += \
    LineageApertureOverlayChopin

# Partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Platform
TARGET_BOARD_PLATFORM := mt6893

# Power
# lineage-libperfmgr = the Pixel libperfmgr power HAL plus the LineageOS device mode extension hook
# (hardware/lineage/interfaces power-libperfmgr: whole_static_libs from soong_config
# power_libperfmgr.mode_extension_lib; pixel-libperfmgr has no such hook). Same wiring as
# android_device_xiaomi_mt6893-common mt6893.mk:246-257. The extension (power/power-mode.cpp, from
# mt6893-common) handles DOUBLE_TAP_TO_WAKE through /dev/xiaomi-touch (frye Q-D3 2026-12-07 00:23 WIB).
PRODUCT_PACKAGES += \
    android.hardware.power-service.lineage-libperfmgr \
    vendor.mediatek.hardware.mtkpower-service.stub

$(call soong_config_set,power_libperfmgr,mode_extension_lib,//$(DEVICE_PATH):libperfmgr-ext-xiaomi)

$(call soong_config_set_bool,libmtkperf_client,powerhalwrap_aidl,true)

PRODUCT_PACKAGES += \
    init.mt6893.power.rc

PRODUCT_PACKAGES += \
    libmtkperf_client_vendor

PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/configs/powerhint.json:$(TARGET_COPY_OUT_VENDOR)/etc/powerhint.json

# Properties
include hardware/mediatek/configs/properties/vendor_logtag.mk

# RIL
ENABLE_VENDOR_RIL_SERVICE := true

# Radio
$(call inherit-product, hardware/mediatek/frameworks/mediatek-frameworks.mk)

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.telephony.ims.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.telephony.ims.xml \
    frameworks/native/data/etc/android.hardware.telephony.gsm.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.telephony.gsm.xml \
    frameworks/native/data/etc/android.hardware.telephony.ims.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.telephony.ims.xml \
    frameworks/native/data/etc/android.software.ipsec_tunnels.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.ipsec_tunnels.xml \
    frameworks/native/data/etc/android.software.ipsec_tunnel_migration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.ipsec_tunnel_migration.xml \
    frameworks/native/data/etc/android.hardware.telephony.euicc.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/android.hardware.telephony.euicc.xml \
    $(DEVICE_PATH)/configs/permissions/privapp-permissions-com.mediatek.ims.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/privapp-permissions-com.mediatek.ims.xml \
    $(DEVICE_PATH)/configs/permissions/privapp-permissions-com.mediatek.telephony.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/privapp-permissions-com.mediatek.telephony.xml \
    $(DEVICE_PATH)/configs/permissions/mediatek-ims-oem-plugin.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/mediatek-ims-oem-plugin.xml

# Sensors
PRODUCT_PACKAGES += \
    android.hardware.sensors-service.multihal \
    android.hardware.sensors@2.0-subhal-impl-1.0 \
    sensors.dynamic_sensor_hal
# TODO(X1): chopin sensor sub-HAL (xiaomi-multihal / stock SCP sensor list);
# the Moto sensors.chopin sub-HAL (sensors/) was removed (Hark decision 2026-12-05).

PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/configs/hals.conf:$(TARGET_COPY_OUT_VENDOR)/etc/sensors/hals.conf \
    frameworks/native/data/etc/android.hardware.sensor.accelerometer.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.accelerometer.xml \
    frameworks/native/data/etc/android.hardware.sensor.compass.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.compass.xml \
    frameworks/native/data/etc/android.hardware.sensor.gyroscope.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.gyroscope.xml \
    frameworks/native/data/etc/android.hardware.sensor.light.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.light.xml \
    frameworks/native/data/etc/android.hardware.sensor.proximity.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.proximity.xml \
    frameworks/native/data/etc/android.hardware.sensor.stepcounter.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.stepcounter.xml \
    frameworks/native/data/etc/android.hardware.sensor.stepdetector.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.stepdetector.xml \
    frameworks/native/data/etc/android.hardware.sensor.dynamic.head_tracker.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.dynamic.head_tracker.xml

# Shipping API level
PRODUCT_SHIPPING_API_LEVEL := 35

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    $(DEVICE_PATH) \
    hardware/mediatek/libmtkperf_client \
    hardware/mediatek/libion_mtk \
    hardware/mediatek \
    hardware/google/pixel/pixelstats \
    hardware/google/pixel/power-libperfmgr \
    hardware/google/interfaces \
    hardware/lineage/interfaces/power-libperfmgr

# Thermal
# init.mi_thermald.rc starts the stock Xiaomi mi_thermald (blob and thermal-*.conf from
# vendor/xiaomi/chopin, chopin-proprietary-files.txt).
PRODUCT_PACKAGES += \
    android.hardware.thermal-service.mediatek \
    init.mi_thermald.rc

PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/configs/thermal_info_config.json:$(TARGET_COPY_OUT_VENDOR)/etc/thermal_info_config.json

# Touch
# xiaomi_touch (/dev/xiaomi-touch) is a kernel module (P4 unit T1, chopin-modules). DT2W goes through the
# power HAL mode extension (Power section). The stock MIUI display/touch HALs stay out of the ROM (frye Q-D2,
# 2026-12-07 00:14 WIB): vendor.xiaomi.hw.touchfeature@1.0-service, vendor.xiaomi.hardware.displayfeature@1.0-service,
# sensors.touch.detect, citsensorservice, toucheventcheck and init.panel_info.sh are in no proprietary-files
# list (docs/2026-12-07-p4-display-touch-userspace-66.md section 4). The Moto touch HAL
# (vendor.lineage.touch-service.motorola) was removed.

# Touch firmware for recovery (frye Q-D4 2026-12-07 00:14 WIB; same copy as gki-porting device.mk:17-25).
# nt36672c_spi.ko is loaded from the vendor ramdisk in recovery
# (device/xiaomi/chopin-kernels 6.6/vendor_ramdisk.modules.load.recovery:139), where /vendor is not
# mounted, and the NT36672C has no flash: it downloads its firmware on every probe and resume. The ACK 6.6
# loader searches /lib/firmware after the firmware_class.path entries (drivers/base/firmware_loader/main.c
# fw_path). Only the fw images (frye Q-D4); the mp (MP selftest) images are installed to /vendor/firmware only.
# Names: novatek,fw-name in chopin-touch.dtsi (cfg_0 panel 36, cfg_1 panel 42).
PRODUCT_COPY_FILES += \
    vendor/xiaomi/chopin/proprietary/vendor/firmware/novatek_nt36672c_k10a_fw01.bin:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/lib/firmware/novatek_nt36672c_k10a_fw01.bin \
    vendor/xiaomi/chopin/proprietary/vendor/firmware/novatek_nt36672c_k10a_fw02.bin:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/lib/firmware/novatek_nt36672c_k10a_fw02.bin

# USB
PRODUCT_PACKAGES += \
    android.hardware.usb-service.mediatek \
    android.hardware.usb.gadget-service.mediatek

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.usb.accessory.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.accessory.xml \
    frameworks/native/data/etc/android.hardware.usb.host.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.host.xml

# Vibrator
# aw8697 (i2c9 0x5a) is an input force-feedback device named "aw8697_haptic"; the QTI
# input-FF HAL (vendor/qcom/opensource/vibrator) drives it. excluded-input-devices.xml keeps
# the haptic input device away from InputReader.
PRODUCT_PACKAGES += \
    vendor.qti.hardware.vibrator.service

PRODUCT_COPY_FILES += \
    vendor/qcom/opensource/vibrator/excluded-input-devices.xml:$(TARGET_COPY_OUT_VENDOR)/etc/excluded-input-devices.xml

# WiFi
$(call soong_config_set_bool,mediatek_wifi_hal,use_pre_baklava_qpr0_struct,true)
PRODUCT_PACKAGES += \
    android.hardware.wifi-service \
    hostapd \
    wpa_supplicant \
    libwifi-hal-wrapper \
    wlan_assistant

PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(DEVICE_PATH)/configs/wifi/,$(TARGET_COPY_OUT_VENDOR)/etc/wifi) \
    frameworks/native/data/etc/android.hardware.wifi.passpoint.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.passpoint.xml \
    frameworks/native/data/etc/android.hardware.wifi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.xml

# Inherit the proprietary files
$(call inherit-product, vendor/motorola/lyriq-chopin/lyriq-chopin-vendor.mk)
# chopin-only blobs (second extract-utils module, chopin-proprietary-files.txt)
$(call inherit-product, vendor/xiaomi/chopin/chopin-vendor.mk)
