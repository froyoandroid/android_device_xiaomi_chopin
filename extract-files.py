#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: 2024 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

from extract_utils.fixups_blob import (
    blob_fixup,
    blob_fixups_user_type,
)

from extract_utils.fixups_lib import (
    lib_fixup_remove,
    lib_fixups,
    lib_fixups_user_type,
)

from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)

namespace_imports = [
    'device/xiaomi/chopin',
    'vendor/xiaomi/chopin',
    'hardware/mediatek',
    'hardware/mediatek/libmtkperf_client',
    'hardware/mediatek/libion_mtk',
]


def lib_fixup_vendor_suffix(lib: str, partition: str, *args, **kwargs):
    return f'{lib}_{partition}' if partition == 'vendor' else None

lib_fixups: lib_fixups_user_type = {
    **lib_fixups,
    (
        'libneuron_graph_delegate.mtk',
        'vendor.mediatek.hardware.apuware.xrp-V1-ndk',
        'vendor.mediatek.hardware.apuware.utils-V1-ndk',
        'vendor.mediatek.hardware.apuware.apusys-V5-ndk',
        'vendor.mediatek.hardware.videotelephony-V1-ndk.so',
    ): lib_fixup_vendor_suffix,
}

blob_fixups: blob_fixups_user_type = {
    'system_ext/priv-app/ImsService/ImsService.apk': blob_fixup()
        .apktool_patch('patches/ImsService/'),
    'system_ext/priv-app/MtkGbaService/MtkGbaService.apk': blob_fixup()
        .apktool_patch('patches/GbaService'),
    'system_ext/lib64/libimsma.so': blob_fixup()
        .replace_needed('libsink.so', 'libsink-mtk.so'),
    'system_ext/lib64/libsink-mtk.so': blob_fixup()
        .add_needed('libaudioclient_shim.so'),
    'vendor/bin/mnld': blob_fixup()
        .replace_needed('android.hardware.sensors-V2-ndk.so', 'android.hardware.sensors-V3-ndk.so')
        .replace_needed('libmnl.so', 'libmnl-mtk.so'),
    ('vendor/lib64/libaalservice.so', 'vendor/lib64/libcam.utils.sensorprovider.so'): blob_fixup()
        .replace_needed('android.hardware.sensors-V2-ndk.so', 'android.hardware.sensors-V3-ndk.so'),
    (
        'vendor/lib64/libcodec2_mtk_vdec.so',
        'vendor/lib64/libcodec2_mtk_venc.so'
    ): blob_fixup()
        .replace_needed('libformatter.so', 'libformatter-mtk.so'),
    'vendor/etc/vintf/manifest/manifest_media_c2_default.xml': blob_fixup()
        .regex_replace(r'\s*<fqname>IComponentStore/default9</fqname>', ''),
    'vendor/bin/hw/android.hardware.audio.service-aidl.mediatek': blob_fixup()
        .replace_needed('android.media.audio.common.types-V5-ndk.so', 'android.media.audio.common.types-V3-ndk.so')
        .replace_needed('libaudio_aidl_conversion_common_ndk.so', 'libaudio_aidl_conversion_common_ndk_prebuilt.so'),
    'vendor/lib64/hw/android.hardware.audio.effect.aidl-impl-mediatek.so': blob_fixup()
        .replace_needed('android.media.audio.common.types-V5-ndk.so', 'android.media.audio.common.types-V3-ndk.so')
        .replace_needed('libtinyxml2.so', 'libtinyxml2-v34.so'),
    'vendor/lib64/android.hardware.audio.core-impl-mediatek.so': blob_fixup()
        .add_needed('libaudioutils_shim.so')
        .replace_needed('android.media.audio.common.types-V5-ndk.so', 'android.media.audio.common.types-V3-ndk.so')
        .replace_needed('libaudio_aidl_conversion_common_ndk.so', 'libaudio_aidl_conversion_common_ndk_prebuilt.so'),
    'vendor/lib64/libaudio_aidl_conversion_common_ndk_prebuilt.so': blob_fixup()
        .replace_needed('android.media.audio.common.types-V5-ndk.so', 'android.media.audio.common.types-V3-ndk.so'),
    'vendor/lib64/hw/android.hardware.soundtrigger3-impl.so': blob_fixup()
        .replace_needed('android.media.audio.common.types-V5-ndk.so', 'android.media.audio.common.types-V3-ndk.so')
        .replace_needed('libaudio_aidl_conversion_common_ndk.so', 'libaudio_aidl_conversion_common_ndk_prebuilt.so'),
    'vendor/lib64/hw/audio.primary.mt6893.so': blob_fixup()
        .replace_needed('libtinyxml2.so', 'libtinyxml2-v34.so'),
    'vendor/lib64/mt6893/libneuron_adapter_mgvi.so': blob_fixup()
        .clear_symbol_version('AHardwareBuffer_allocate')
        .clear_symbol_version('AHardwareBuffer_createFromHandle')
        .clear_symbol_version('AHardwareBuffer_describe')
        .clear_symbol_version('AHardwareBuffer_getNativeHandle')
        .clear_symbol_version('AHardwareBuffer_lock')
        .clear_symbol_version('AHardwareBuffer_release')
        .clear_symbol_version('AHardwareBuffer_unlock'),
    'vendor/lib64/libneuralnetworks_sl_driver_mtk_legacy_prebuilt.so': blob_fixup()
        .clear_symbol_version('AHardwareBuffer_allocate')
        .clear_symbol_version('AHardwareBuffer_createFromHandle')
        .clear_symbol_version('AHardwareBuffer_describe')
        .clear_symbol_version('AHardwareBuffer_getNativeHandle')
        .clear_symbol_version('AHardwareBuffer_lock')
        .clear_symbol_version('AHardwareBuffer_release')
        .clear_symbol_version('AHardwareBuffer_unlock')
        .add_needed('libbase_shim.so'),
    ('vendor/lib64/vendor.mediatek.hardware.camera.isphal-V1-ndk.so', 'vendor/lib64/libmtkcam_grallocutils.so'): blob_fixup()
        .replace_needed('android.hardware.graphics.common-V5-ndk.so', 'android.hardware.graphics.common-V7-ndk.so'),
    'vendor/lib64/libmtkcam_hal_aidl_common.so': blob_fixup()
        .replace_needed('android.hardware.camera.common-V2-ndk.so', 'android.hardware.camera.common-V1-ndk.so'),
    'vendor/lib64/libcam.utils.sensorprovider.so': blob_fixup()
        .replace_needed('android.hardware.sensors-V2-ndk.so', 'android.hardware.sensors-V3-ndk.so'),
    (
        'vendor/bin/hw/android.hardware.graphics.allocator-V2-service-mediatek',
        'vendor/lib64/egl/mt6893/libGLES_mali.so',
        'vendor/lib64/hw/mt6893/android.hardware.graphics.allocator-V2-mediatek.so',
        'vendor/lib64/hw/mt6893/mapper.mediatek.so',
        'vendor/lib64/libaimemc.so',
        'vendor/lib64/libcodec2_fsr.so',
        'vendor/lib64/libgpud.so',
        'vendor/lib64/vendor.mediatek.hardware.pq_aidl-V2-ndk.so',
        'vendor/lib64/vendor.mediatek.hardware.pq_aidl-V4-ndk.so',
    ): blob_fixup()
        .replace_needed('android.hardware.graphics.common-V5-ndk.so', 'android.hardware.graphics.common-V7-ndk.so'),
    'vendor/lib64/vendor.mediatek.hardware.pq_aidl-V7-ndk.so': blob_fixup()
        .replace_needed('android.hardware.graphics.common-V4-ndk.so', 'android.hardware.graphics.common-V7-ndk.so'),
    (
        'vendor/lib64/hw/hwcomposer.mt6893.so',
        'vendor/lib64/hw/vendor.mediatek.hardware.pq_aidl-impl.so',
        'vendor/lib64/libpqxmlparser.so',
        'vendor/lib64/librt_extamp_intf.so',
        'vendor/lib64/libsilkybrightnesscore.so'
    ): blob_fixup()
        .replace_needed('libtinyxml2.so', 'libtinyxml2-v34.so'),
    'vendor/lib64/libBSTSWAD.so': blob_fixup()
        .clear_symbol_version('AHardwareBuffer_allocate')
        .clear_symbol_version('AHardwareBuffer_describe')
        .clear_symbol_version('AHardwareBuffer_lock')
        .clear_symbol_version('AHardwareBuffer_lockPlanes')
        .clear_symbol_version('AHardwareBuffer_release')
        .clear_symbol_version('AHardwareBuffer_unlock'),
    (
        'vendor/lib64/hw/audio.primary.mt6893.so',
        'vendor/lib64/android.hardware.bluetooth.audio-impl-mediatek.so',
        'vendor/lib64/libbluetooth_audio_session_aidl_mtk.so',
    ): blob_fixup()
        .replace_needed('vendor.mediatek.hardware.bluetooth.audio-V1-ndk.so', 'vendor.mediatek.hardware.bluetooth.audio-V3-ndk.so'),
}  # fmt: skip

# Generates vendor/motorola/lyriq-chopin (froyoandroid/android_vendor_motorola_lyriq-chopin-private)
# from the chopin dump; the device dir is device/xiaomi/chopin.
module = ExtractUtilsModule(
    'lyriq-chopin',
    'motorola',
    device_rel_path='device/xiaomi/chopin',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    namespace_imports=namespace_imports,
    # lyriq firmware images must never reach chopin (proprietary-firmware.txt).
    add_firmware_proprietary_file=False,
)

# Xiaomi Microtrust (isee) services in vendor/xiaomi/chopin start on demand only
# (frye 2026-12-06: "wait until someone calls it"; docs/2026-12-06-mtee-ondemand-66.md).
# The stock rc files start them on sys.boot_completed && ro.boot.tee_type=2 (soter
# on class hal). The fixups drop that trigger, add `disabled` and declare every
# interface each binary registers (registerAsService("default") of the interface
# and its whole inheritance chain), so hwservicemanager starts them through
# ctl.interface_start when a client calls getService(). The stock binaries are
# not lazy HALs (no LazyServiceRegistrar), so once started they keep running.
def blob_fixup_hidl_on_demand(*fqnames: str) -> blob_fixup:
    interfaces = ''.join(f'    interface {fqname} default\n' for fqname in fqnames)
    return (
        blob_fixup()
        .regex_replace(
            r'\n\non property:sys\.boot_completed=1 && property:ro\.boot\.tee_type=2\n    start \S+\n',
            '\n',
        )
        .regex_replace(r'    disabled\n', interfaces + '    disabled\n')
    )


# Byte patch at a fixed file offset, for hardcoded strings in stock binaries. The
# new bytes are NUL-padded to the length of the old ones (no section moves) and the
# exact old bytes must be found at the offset, so a different blob fails loudly
# instead of being patched in the wrong place. Re-running on an already patched
# copy is a no-op.
def blob_fixup_patch_bytes(offset: int, old: bytes, new: bytes) -> blob_fixup:
    if len(new) > len(old):
        raise ValueError(f'patch at {offset:#x}: new ({len(new)}) longer than old ({len(old)})')
    padded = new + b'\x00' * (len(old) - len(new))

    def patch(ctx, file, file_path, *args, **kwargs):
        with open(file_path, 'rb+') as f:
            f.seek(offset)
            cur = f.read(len(old))
            if cur == padded:
                return
            if cur != old:
                raise ValueError(f'{file_path}: unexpected bytes at {offset:#x}: {cur!r}')
            f.seek(offset)
            f.write(padded)

    return blob_fixup().call(patch, need_tmp_dir=False)


# Camera (camera blob unit, docs/2026-12-06-p4-3-camera-blobs-66.md section 4.2), carried from the
# chopin gki-porting extract-files.py: A13 MTK camera blobs allocate `new GraphicBuffer(...)` with
# sizeof == 0x100, while the current libui GraphicBuffer is 0xd30 bytes (DependencyMonitor,
# frameworks/native df868baf2a), so the ctor would overflow the chunk and corrupt the HAL heap.
# Patch the operator new size: movz w0, #0x100 -> movz w0, #0xd30. The old instruction must be
# found at each offset (a different blob fails loudly); an already patched copy is left as is.
def graphicbuffer_size_fixup(offsets: list[int]):
    def impl(ctx, file, file_path, *args, **kwargs):
        with open(file_path, 'rb') as f:
            data = bytearray(f.read())
        for off in offsets:
            ins = bytes(data[off:off + 4])
            if ins == b'\x00\xa6\x81\x52':
                continue
            if ins != b'\x00\x20\x80\x52':
                raise ValueError(f'{file_path}: unexpected insn at {off:#x}: {ins.hex()}')
            data[off:off + 4] = b'\x00\xa6\x81\x52'
        with open(file_path, 'wb') as f:
            f.write(data)

    return impl


blob_fixups_chopin: blob_fixups_user_type = {
    # batterysecret (charger T18, Hark decision 2026-12-06; docs/2026-12-06-charger-b2-audit-66.md
    # section 24). The stock binary hardcodes the 4.14/4.19 gauge path
    # /sys/devices/platform/11015000.i2c0/i2c-0/0-0055/verify_digest (.rodata 0x13cd, 62 bytes +
    # NUL, referenced only at its start). On 6.6 the i2c0 node sits under /soc
    # (.../soc/11015000.i2c/...), 3 bytes too long for an in-place patch, so it becomes the
    # path-agnostic /sys/class/power_supply/bms/device/verify_digest: bq28z610 registers the
    # "bms" psy with the gauge i2c client as parent and puts verify_digest on that client.
    'vendor/bin/batterysecret': blob_fixup_patch_bytes(
        0x13CD,
        b'/sys/devices/platform/11015000.i2c0/i2c-0/0-0055/verify_digest\x00',
        b'/sys/class/power_supply/bms/device/verify_digest\x00',
    ),
    # Stock rc: same triggers and service options; the stock seclabel names the stock
    # domain "batterysecret", which this tree does not define. The binary is labelled
    # vendor_batterysecret_exec and init_daemon_domain() does the transition (as in the
    # 4.19 mt6893-common port).
    # frye 2026-12-06 13:03: drop the six /sys/class/usbpd/usbpd0/* chmods (Qualcomm
    # qpnp-pdphy leftovers; MTK uses Charging_Adapter/pd_adapter and the daemon runs as root).
    'vendor/etc/init/init.batterysecret.rc': blob_fixup()
        .regex_replace(r'    seclabel u:r:batterysecret:s0\n', '')
        .regex_replace(r'    chmod 0664 /sys/class/usbpd/usbpd0/[a-z_]+\n', ''),
    # Microtrust (frye Q-SE1, 2026-12-07 16:45 WIB; docs/2026-12-07-selinux-cleanup-66.md): on 6.6
    # utos is a reg-less child of /soc, so the platform device is soc:utos (same path as the
    # sepolicy/vendor/genfs_contexts soc:utos line). The stock rc chowns five attributes under
    # the 4.14/4.19 path /sys/bus/platform/devices/utos/; rewrite every occurrence.
    'vendor/etc/init/microtrust.rc': blob_fixup()
        .regex_replace(r'/sys/bus/platform/devices/utos/', '/sys/bus/platform/devices/soc:utos/'),
    'vendor/etc/init/vendor.microtrust.hardware.soter@1.0-service.rc': blob_fixup()
        .regex_replace(
            r'    group system\n',
            '    group system\n'
            '    interface vendor.microtrust.hardware.soter@1.0::ISoter default\n'
            '    disabled\n',
        ),
    'vendor/etc/init/vendor.xiaomi.hardware.mfidoca@1.0-iseeservice.rc': blob_fixup_hidl_on_demand(
        'vendor.xiaomi.hardware.mfidoca@1.0::IFidoService',
    ),
    'vendor/etc/init/vendor.xiaomi.hardware.mlipay@1.1-iseeservice.rc': blob_fixup_hidl_on_demand(
        'vendor.xiaomi.hardware.mlipay@1.0::IMlipayService',
        'vendor.xiaomi.hardware.mlipay@1.1::IMlipayService',
    ),
    'vendor/etc/init/vendor.xiaomi.hardware.mtdservice@1.2-iseeservice.rc': blob_fixup_hidl_on_demand(
        'vendor.xiaomi.hardware.mtdservice@1.0::IMTService',
        'vendor.xiaomi.hardware.mtdservice@1.1::IMTService',
        'vendor.xiaomi.hardware.mtdservice@1.2::IMTService',
    ),
    'vendor/etc/init/vendor.xiaomi.hardware.tidaservice@1.1-iseeservice.rc': blob_fixup_hidl_on_demand(
        'vendor.xiaomi.hardware.tidaservice@1.0::ITidaService',
        'vendor.xiaomi.hardware.tidaservice@1.1::ITidaService',
    ),
    'vendor/etc/init/vendor.xiaomi.hardware.vsimapp@1.0-iseeservice.rc': blob_fixup_hidl_on_demand(
        'vendor.xiaomi.hardware.vsimapp@1.0::IVSIMService',
    ),
    # NFC (P3 userspace, frye decision 2026-12-06 16:13 WIB): no ST firmware debug
    # traces, no RF parameter auto switch.
    'vendor/etc/libnfc-hal-st.conf': blob_fixup()
        .regex_replace(r'\nSTNFC_FW_DEBUG_ENABLED=1\n', '\nSTNFC_FW_DEBUG_ENABLED=0\n'),
    'vendor/etc/libnfc-nci.conf': blob_fixup()
        .regex_replace(r'\nRF_PARAMS_AUTO_SWITCH=1\n', '\nRF_PARAMS_AUTO_SWITCH=0\n'),
    # Camera legacy ION (frye Q-CU1 b / Q-CU2 / Q-CU3, 2026-12-06 21:16 WIB;
    # docs/2026-12-06-p4-3-camera-userspace-u1-u4-66.md section 1.6). These MIUI camera blobs
    # run the MTK legacy ION path (mt_ion_open + ion_custom_ioctl(ION_MM_GET_IOVA)); on 6.6
    # it is served by the camera-only device/xiaomi/chopin camera/libion_camshim (dma-heap +
    # /dev/camera-mem). Only these blobs load it, so the AOSP libion / LineageOS libion_mtk
    # stubs stay in place for everything else. libion.so is dropped where the blob also
    # needs libion_mtk.so: the shim exports every ion_* symbol they import.
    (
        'vendor/lib64/libcamdrv_imem.so',
        'vendor/lib64/libdip_imem.so',
        'vendor/lib64/libmtkcam_fdvt.so',
        'vendor/lib64/libSuperSensor.so',
        'vendor/lib64/libmialgo_ie_capture.so',
        'vendor/lib64/libmialgo_video_enhance.so',
    ): blob_fixup()
        .replace_needed('libion_mtk.so', 'libion_camshim.so')
        .remove_needed('libion.so'),
    # libmtkcam_3rdparty.customer also gets the GraphicBuffer size patch (below, carried set);
    # the size patch runs first, then patchelf.
    'vendor/lib64/libmtkcam_3rdparty.customer.so': blob_fixup()
        .call(graphicbuffer_size_fixup([0x86f18, 0x87008, 0x87400]), need_tmp_dir=False)
        .replace_needed('libion.so', 'libion_camshim.so'),
    # Camera, carried from the chopin gki-porting extract-files.py (camera blob unit, Hark decision
    # 2026-12-06; docs/2026-12-06-p4-3-camera-blobs-66.md section 4.2). The vendor/xiaomi/chopin
    # copies of these 12 blobs already carry exactly these edits.
    'vendor/bin/hw/camerahalserver': blob_fixup()
        .binary_regex_replace(b'/system/lib64', b'/vendor/lib64'),
    (
        'vendor/lib64/hw/android.hardware.camera.provider@2.6-impl-mediatek.so',
        'vendor/lib64/libmtkcam_stdutils.so',
    ): blob_fixup()
        .replace_needed('libutils.so', 'libutils-v32.so'),
    (
        'vendor/lib64/libSQLiteModule_VER_ALL.so',
        'vendor/lib64/lib3a.flash.so',
        'vendor/lib64/lib3a.ae.stat.so',
        'vendor/lib64/lib3a.sensors.color.so',
        'vendor/lib64/lib3a.sensors.flicker.so',
        'vendor/lib64/libaaa_ltm.so',
    ): blob_fixup()
        .add_needed('liblog.so'),
    'vendor/lib64/libcam.halisp.so': blob_fixup()
        .call(graphicbuffer_size_fixup([0x1b070]), need_tmp_dir=False),
    'vendor/lib64/libcam.isptuning.so': blob_fixup()
        .call(graphicbuffer_size_fixup([0xb220c]), need_tmp_dir=False),
}  # fmt: skip

# Second module: chopin-only blobs (Microtrust/beanpod TEE, later units) from
# chopin-proprietary-files.txt into vendor/xiaomi/chopin
# (froyoandroid/android_vendor_xiaomi_chopin, lyriq-6.6). It only reads the
# chopin list, never proprietary-files.txt. Extract it alone with
# `./extract-files.py --only-name chopin <dump>`.
module_chopin = ExtractUtilsModule(
    'chopin',
    'xiaomi',
    device_rel_path='device/xiaomi/chopin',
    skip_main_proprietary_file=True,
    blob_fixups=blob_fixups_chopin,
    # device/xiaomi/chopin: libion_camshim, NEEDED by the patched camera blobs.
    # hardware/mediatek (libladder, mtkpower HIDL) and hardware/mediatek/libion_mtk: NEEDED by
    # the MIUI camera blobs (camera blob unit, docs/2026-12-06-p4-3-camera-blobs-66.md 4.5).
    namespace_imports=[
        'vendor/motorola/lyriq-chopin',
        'device/xiaomi/chopin',
        'hardware/mediatek',
        'hardware/mediatek/libion_mtk',
    ],
)
module_chopin.add_proprietary_file('chopin-proprietary-files.txt')

if __name__ == '__main__':
    utils = ExtractUtils(module, [module_chopin])
    utils.run()
