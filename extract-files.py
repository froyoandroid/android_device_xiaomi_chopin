#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

from extract_utils.fixups_blob import (
    blob_fixup,
    blob_fixups_user_type,
)
from extract_utils.fixups_lib import (
    lib_fixups,
    lib_fixups_user_type,
)
from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)

namespace_imports = [
    'device/xiaomi/chopin',
    'device/xiaomi/mt6893-common',
    'hardware/mediatek',
    'hardware/xiaomi',
    'vendor/xiaomi/mt6893-common',
]

lib_fixups: lib_fixups_user_type = {
    **lib_fixups,
}

def graphicbuffer_size_fixup(offsets: list[int]):
    # A13 MTK camera blobs allocate `new GraphicBuffer(...)` with sizeof == 0x100.
    # A17 libui GraphicBuffer is 0xd30 bytes (DependencyMonitor, frameworks/native
    # df868baf2a), so the ctor overflows the chunk and corrupts the HAL heap.
    # Patch the operator new size: movz w0, #0x100 -> movz w0, #0xd30.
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


def sdk_sr_android_release_fixup(offset: int):
    # On Mali-G57/G77 libsdk_sr loads its android_s OpenCL program binary
    # only when atoi(ro.build.version.release) == 12 and falls back to the
    # legacy one for any other release. Pin the parsed release to 12:
    # bl atoi -> mov w0, #12.
    def impl(ctx, file, file_path, *args, **kwargs):
        with open(file_path, 'rb') as f:
            data = bytearray(f.read())
        ins = bytes(data[offset:offset + 4])
        if ins == b'\x80\x01\x80\x52':
            return
        if ins != b'\xa2\x43\xff\x97':
            raise ValueError(f'{file_path}: unexpected insn at {offset:#x}: {ins.hex()}')
        data[offset:offset + 4] = b'\x80\x01\x80\x52'
        with open(file_path, 'wb') as f:
            f.write(data)

    return impl


blob_fixups: blob_fixups_user_type = {
    # The 4.19 gauge path does not exist on 6.12; verify_digest sits on the
    # gauge device behind the bms power supply. Pad to the old length.
    'vendor/bin/batterysecret': blob_fixup()
        .binary_regex_replace(rb'/sys/devices/platform/11015000\.i2c0/i2c-0/0-0055/verify_digest',
                              b'/sys/class/power_supply/bms/device/verify_digest' + b'\x00' * 14),
    ('vendor/lib64/hw/android.hardware.camera.provider@2.6-impl-mediatek.so', 'vendor/lib64/libmtkcam_stdutils.so'): blob_fixup()
        .replace_needed('libutils.so', 'libutils-v32.so'),
    ('vendor/lib64/libSQLiteModule_VER_ALL.so', 'vendor/lib64/lib3a.flash.so', 'vendor/lib64/lib3a.ae.stat.so', 'vendor/lib64/lib3a.sensors.color.so', 'vendor/lib64/lib3a.sensors.flicker.so', 'vendor/lib64/libaaa_ltm.so'): blob_fixup()
        .add_needed('liblog.so'),
    'vendor/lib64/hw/sensors.mt6893.so': blob_fixup()
        .replace_needed('libstagefright_foundation.so', 'libstagefright_foundation-v33.so'),
    'vendor/bin/hw/camerahalserver': blob_fixup()
        .binary_regex_replace(b'/system/lib64', b'/vendor/lib64'),
    'vendor/lib64/libcam.halisp.so': blob_fixup()
        .call(graphicbuffer_size_fixup([0x1b070]), need_tmp_dir=False),
    'vendor/lib64/libcam.isptuning.so': blob_fixup()
        .call(graphicbuffer_size_fixup([0xb220c]), need_tmp_dir=False),
    # Camera blobs on the legacy MediaTek ION path load libion_camshim, which
    # serves it from dma-heaps and /dev/camera-mem on the GKI kernel.
    (
        'vendor/lib64/libcamdrv_imem.so',
        'vendor/lib64/libdip_imem.so',
        'vendor/lib64/libSuperSensor.so',
    ): blob_fixup()
        .replace_needed('libion_mtk.so', 'libion_camshim.so')
        .remove_needed('libion.so'),
    # The camera algorithms pass the NeuroPilot 4 QoSOptions; the runtime
    # takes the NeuroPilot 5 layout. libneuron_qoscomp converts it and hands
    # every other symbol through to the runtime.
    (
        'vendor/lib64/libmialgo_ie_capture.so',
        'vendor/lib64/libmialgo_video_enhance.so',
    ): blob_fixup()
        .replace_needed('libion_mtk.so', 'libion_camshim.so')
        .remove_needed('libion.so')
        .replace_needed('libneuron_runtime.so', 'libneuron_qoscomp.so'),
    ('vendor/lib64/libcamalgo.ainr.so', 'vendor/lib64/libcamalgo.aihdr.so'): blob_fixup()
        .binary_regex_replace(b'/vendor/lib64/libneuron_runtime.so',
                              b'/vendor/lib64/libneuron_qoscomp.so'),
    'vendor/lib64/libmtkcam_fdvt.so': blob_fixup()
        .replace_needed('libion_mtk.so', 'libion_camshim.so')
        .remove_needed('libion.so')
        .replace_needed('libdpframework.so', 'libdpframework-mms.so'),
    # The display stack's libdpframework has a larger DpIspStream than the
    # camera blobs were built against: libdip_postproc allocates 0x15ab0
    # bytes and its constructor writes past the end. Link the camera to the
    # stock libdpframework the common tree ships for mms.
    (
        'vendor/lib64/lib_bsscore.so',
        'vendor/lib64/libcam.feature_utils.so',
        'vendor/lib64/libcam.iopipe.so',
        'vendor/lib64/libdip_postproc.so',
        'vendor/lib64/libfeature.face.so',
        'vendor/lib64/libfeature.vsdof.hal.so',
        'vendor/lib64/libimageio_plat_drv.so',
        'vendor/lib64/libmfllcore.so',
        'vendor/lib64/libmsnr.so',
        'vendor/lib64/libmtkcam.featurepipe.capture.so',
        'vendor/lib64/libmtkcam.featurepipe.depthmap.so',
        'vendor/lib64/libmtkcam.featurepipe.streaming.so',
        'vendor/lib64/libmtkcam.featurepipe.vsdof_util.so',
        'vendor/lib64/libmtkcam_3rdparty.mtk.so',
        'vendor/lib64/libmtkcam_3rdparty.so',
        'vendor/lib64/libmtkcam_mfb.so',
        'vendor/lib64/libmtkcam_pipelinemodel_isp.so',
    ): blob_fixup()
        .replace_needed('libdpframework.so', 'libdpframework-mms.so'),
    # JpegNode has the HEIF output of the 4.14 encoder built in: a 79 byte header
    # and the tile table in the last 4096 bytes. The lyriq encoder writes a 78 byte
    # header and an 8 byte trailer behind the table.
    'vendor/lib64/libmtkcam_hwnode.so': blob_fixup()
        .replace_needed('libdpframework.so', 'libdpframework-mms.so')
        .binary_regex_replace(b'\xe2\x03\x18\xaa\xe3\x09\x80\x52', b'\xe2\x03\x18\xaa\xc3\x09\x80\x52')
        .binary_regex_replace(b'\x02\\?\x01\x91\x03\x05\x40\xd1', b'\x02\x3b\x01\x91\x03\x05\x40\xd1')
        .binary_regex_replace(b'\xff\x03\x11\xd1\xf3\x03\x03\xaa\xf7\x03\x02\xaa\xf4\x03\x00\xaa',
                              b'\xff\x03\x11\xd1\x73\x20\x00\xd1\xf7\x03\x02\xaa\xf4\x03\x00\xaa'),
    # libdmabufheap answers CheckIonSupport() with false, which sends imgbuf down
    # an IMEM path that only aborts. Bind the import to the shim's same-length
    # replacement, which answers true.
    'vendor/lib64/libmtkcam_imgbuf.so': blob_fixup()
        .binary_regex_replace(b'_ZN15BufferAllocator15CheckIonSupportEv',
                              b'camshim_imgbuf_check_ion_support_always')
        .replace_needed('libion_mtk.so', 'libion_camshim.so')
        .remove_needed('libion.so'),
    'vendor/lib64/libmtkcam_3rdparty.customer.so': blob_fixup()
        .call(graphicbuffer_size_fixup([0x86f18, 0x87008, 0x87400]), need_tmp_dir=False)
        .replace_needed('libion.so', 'libion_camshim.so'),
    'vendor/lib64/libsdk_sr.so': blob_fixup()
        .call(sdk_sr_android_release_fixup(0xb5ed8), need_tmp_dir=False),

    'vendor/lib64/libmtkcam_grallocutils.so': blob_fixup()
        .replace_needed('android.hardware.graphics.common-V5-ndk.so', 'android.hardware.graphics.common-V7-ndk.so'),

}  # fmt: skip

module = ExtractUtilsModule(
    'chopin',
    'xiaomi',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    namespace_imports=namespace_imports,
    add_firmware_proprietary_file=True,
)

if __name__ == '__main__':
    utils = ExtractUtils.device_with_common(module, 'mt6893-common', module.vendor)
    utils.run()
