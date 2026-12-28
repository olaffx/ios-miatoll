# ios-miatoll: iOS 16 on the Redmi Note 9 Pro, with GPU rendering

iOS 16.7.16 (`20H392`, iPhone X userland) on the Redmi Note 9 Pro (`joyeuse`, SM7125 / Snapdragon 720G). Experimental: not a daily phone OS.

## Status

**On a tested Redmi Note 9 Pro, iOS boots and the home screen is drawn by the Adreno 618, with small visual glitches.** One phone, a handful of boots.

| Area           | Evidence & Remaining Work                                                                                                                                                   |
| -------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Boot & root    | Root in `userdata`, booted with `fastboot boot`. The first boot after a flash takes about 20 minutes                                                                          |
| GPU            | `backboardd` composites through `SweetMetal2` with no failed GPU jobs in the captured log. Some surface layouts are refused (rows not 64-byte aligned), the likely glitch cause |
| Apps           | `tools/root-gpu-apps.sh` moves Apple's staged stock apps into `/Applications`; app behaviour with this image is not yet verified                                              |
| Networking     | Patches 0099–0104 import Topaz WLAN and seed a DHCP service for the kernel-only `en0`; association, DHCP and traffic unverified                                             |
| QEMU           | Virtual HFS root runs launchd, backboardd and SpringBoard, renders lock and home screens, unlocks with synthetic input and opens Settings                                    |
| Other hardware | Audio, cameras, sensors, cellular and power management unverified; substantial parts of Apple's security model are disabled                                                  |

## Install

**This erases all Android data** (iOS takes the whole `userdata` partition). You need an unlocked bootloader, a Linux PC and an OrangeFox recovery image. Back up `persist`, `modemst1`, `modemst2`, `fsg`, `fsc`, `boot`, `dtbo` and `vbmeta` first.

1. **Kernel and GPU driver.** Run the `XNU` and `Joyeuse GPU Userland` workflows, then download the `joyeuse-xnu` artifact to `xnu/out` and `joyeuse-gpu-userland` to a folder of its own.
2. **iOS root.** Build it on Linux by following [INSTALL.md on `miatoll`](https://github.com/olaffx/ios-miatoll/blob/miatoll/INSTALL.md), step 1. Before the `img2simg` command, run this from a `gpu` checkout:
   ```sh
   tools/root-gpu-apps.sh ios16-root-miatoll.img SweetMetal2.bundle
   ```
3. **Phone files.** Put these in `fw/`: your stock `boot.img`, the iPhone X `d22ap.adt`, and from the phone's `/vendor/firmware/`: `focaltech_ts_fw_huaxing.bin` (Huaxing FT8756 panel), `a618_gmu.bin`, `a630_sqe.fw`, `a615_zap.mdt`, `a615_zap.b02`.
4. **Boot image** (needs `clang`, `ld.lld` and `llvm-objcopy`):
   ```sh
   mkdir -p out
   python3 tools/unpack_bootv2.py fw/boot.img out/stock
   python3 tools/mkadt.py out/joyeuse.adt --highmem --product fw/d22ap.adt --touch-firmware fw/focaltech_ts_fw_huaxing.bin
   tools/cmdline.sh gpu > out/cmdline.txt
   python3 tools/mkpayload.py xnu/out/kernel.development.sweet out/joyeuse.adt out/payload.bin --cmdline-file out/cmdline.txt
   python3 tools/build-shim.py out/stock/dtb out/payload.bin out/shim-boot.img
   ```
5. **Flash and boot** from fastboot (Power + Volume down):
   ```sh
   fastboot -S 512M flash userdata ios16-root-miatoll.simg
   fastboot boot out/shim-boot.img
   ```

The first boot takes about 20 minutes. Do not restart early. `fastboot boot` loads into RAM, so run it again after every reboot.

### Problems

| Symptom | Fix |
| --- | --- |
| `fastboot boot` stalls at `Sending` after a flash | Restart into fastboot with Power + Volume down and run it again |
| Panic `no GPT partition named "iosroot"` | Boot arguments need `ufsroot=userdata` |
| Read the kernel log | Boot OrangeFox, then `tools/sweet-log-pull.sh logs/boot.txt` |

## Development

`mise run check` runs the checks. More on GPU rendering: [GPU.md](GPU.md). Keep firmware, IPSW parts, partition backups, logs and generated images out of git.

## Credits & Licences

The GPU port and joyeuse tooling come from [maxexcloo/ios-joyeuse](https://github.com/maxexcloo/ios-joyeuse), itself built on this project and [dipa-studio/ios-sweet](https://github.com/dipa-studio/ios-sweet), retaining the [MIT License](LICENSE). The miatoll additions use the same licence (Copyright (c) 2026 the ios-miatoll contributors). Patches modify Apple's XNU 8796.141.3 under APSL 2.0; upstream files retain their own licences.

Patches 0001–0081, the shim and most tools originate in ios-sweet; the later miatoll work supplies the board profile and touch support. Networking imports use [MakrSas/ios-topaz](https://github.com/MakrSas/ios-topaz) with miatoll constants. The dyld policy follows [ios-flame](https://github.com/NWylynko/ios-flame/tree/745c4341af86089efb0df851fa8a27fb8face624); the QEMU virtio block transport derives from [HakiOS](https://github.com/oosexgang/hakios-xnu-kernel/tree/63fc2b4633bac3af8e57dadab9f5a8d4cb940438), retaining its APSL provenance. Vendor firmware and Apple's iOS files are supplied locally.

Reference work, not vendored: [DC28088's native Adreno/Metal branch](https://github.com/DC28088/ios-sweet), [ios-sweet-gpu](https://github.com/limonetexd/ios-sweet-gpu), the [Pixel ports](https://github.com/denialofgravity/ios-redfin) and Linux's [SM7125 board](https://github.com/torvalds/linux/blob/master/arch/arm64/boot/dts/qcom/sm7125-xiaomi-common.dtsi) and [SC7180 base](https://github.com/torvalds/linux/blob/master/arch/arm64/boot/dts/qcom/sc7180.dtsi) trees.
