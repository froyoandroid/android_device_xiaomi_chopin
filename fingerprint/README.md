# chopin fingerprint HAL wrapper

AIDL `android.hardware.biometrics.fingerprint-service.xiaomi` (IFingerprint/default v4) over the stock
legacy fingerprint HAL modules fingerprint.fpc_isee.default.so / fingerprint.goodix.default.so
(vendor/xiaomi/chopin, chopin-proprietary-files.txt).

Source: froyoandroid/android_hardware_xiaomi, branch lyriq-6.6, commit
948c66e027b2 ("xiaomi: Move megvii stub to compat repo"), a fork of LineageOS android_hardware_xiaomi.

| Here | Upstream path | Change |
|---|---|---|
| `*.cpp`, `*.h`, `include/Legacy2Aidl.h`, `Android.bp`, `*.rc`, `*.xml`, `fingerprint.sysprop` | `aidl/fingerprint/` | none (byte-identical) |
| `udfps/UdfpsHandler.cpp`, `udfps/include/UdfpsHandler.h`, `udfps/include/fingerprint.h` | `fingerprint/` | none (byte-identical) |
| `udfps/Android.bp` | `fingerprint/Android.bp` | `libudfps_extension.xiaomi` stanza dropped, provenance comment added |
| - | `fingerprint/UdfpsExtension.cpp` | not copied (SurfaceFlinger UDFPS extension; chopin is side-mounted) |

Copied instead of adding hardware/xiaomi to the build because that repo is one soong namespace whose
HIDL interface libraries clash by name with the stock prebuilts in vendor/xiaomi/chopin
(frye decision Q-P41-1 = (c), 2026-12-06; docs/2026-12-06-p4-fingerprint-66.md section P4-1c).
Licenses: the SPDX Apache-2.0 headers of the upstream files are kept.
Sensor type comes from persist.vendor.fingerprint.type (vendor.prop: side).
