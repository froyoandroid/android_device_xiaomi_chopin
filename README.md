AOSP Device Tree for POCO X3 GT (chopin), based on the Motorola Edge 40 (lyriq) tree

| Basic                   | Spec Sheet                                                                                                                     |
| -----------------------:|:------------------------------------------------------------------------------------------------------------------------------ |
| CPU                     | Octa-core (4x2.6 GHz Cortex-A78 & 4x2.0 GHz Cortex-A55)                                                 |
| Chipset                 | MediaTek Dimensity 8020 (6 nm)                                                                                       |
| GPU                     | Mali-G77 MC9                                                                                                                   |
| Memory                  | 8 GB RAM                                                                                                                     |
| Shipped Android Version | 13.0                                                                                                                           |
| Storage                 | 128/256 GB, UFS 3.1                                                                                                                    |
| Battery                 | Non-removable Li-Po 4400 mAh battery 68W wired, 15W wireless                                                                                           |
| Display                 | P-OLED 144Hz, 1B colors, HDR10+, 1200 nits (peak)                               |
| Camera (Back)(Main)     | 50 MP, f/1.4, (wide), 1/1.55", 1.0µm, multi-directional PDAF, OIS                                                                                 |
| Camera (Front)          | 32 MP, f/2.4, (wide), 0.7µm                                                                                                                          |

## Sources (lyriq-6.6 line)
Repo list for the build: local_manifests/chopin.xml (copy it to .repo/local_manifests/). hardware/mediatek
is the froyoandroid fork on lyriq-6.6 (LineageOS android_hardware_mediatek parts the lyriq blobs and this
tree need were ported verbatim on 2026-12-06), not LineageOS's own; there is no lineage.dependencies on
purpose (roomservice only fetches LineageOS repos). UNCOMPILED.

## Device picture
![chopin](https://fdn2.gsmarena.com/vv/pics/motorola/motorola-edge40-5.jpg)

```
#
# Copyright (C) The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#
```
