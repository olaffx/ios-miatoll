# GPU rendering on joyeuse (experimental)

Tested on one Redmi Note 9 Pro: the home screen is drawn by the Adreno 618.
Small visual glitches remain; the driver refuses surface rows that are not
64-byte aligned (`TU: warning: sweet: explicit layout refused` in the log).

Kernel patches and the driver come from
[maxexcloo/ios-joyeuse](https://github.com/maxexcloo/ios-joyeuse).

1. Build the kernel (`xnu.yaml`) and the driver (`gpu-userland.yaml`) workflows.
2. Build the root as in [INSTALL.md on `miatoll`](https://github.com/olaffx/ios-miatoll/blob/miatoll/INSTALL.md), then, before flashing:
   `tools/root-gpu-apps.sh ios16-root-miatoll.img SweetMetal2.bundle`
   and convert it with `img2simg`.
3. Build the boot image as in [README.md](README.md), with the arguments from
   `tools/cmdline.sh gpu` (root in `userdata`, `sweetgpu=9 sweetmtl=2`).
   Hardware device trees also need the phone's touch and Adreno firmware.
4. Flashing erases `userdata`. The first boot takes about 20 minutes.
