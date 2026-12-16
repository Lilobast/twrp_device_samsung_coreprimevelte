# TWRP 3.7 for the Samsung Galaxy Core Prime VE LTE (SM-G361F, coreprimevelte)

TWRP 3.7.0_9 device tree for the Marvell PXA1908 Core Prime VE LTE.

What works: boot, display, touch, adb, adb sideload, MTP, zip install,
backup/restore, and decryption of LineageOS 16.0 full-disk encryption
(PIN, password or pattern) through the phone's TEE keymaster.

## Build

Uses the [minimal TWRP manifest](https://github.com/minimal-manifest-twrp/platform_manifest_twrp_omni),
branch `twrp-9.0`.

```
repo init -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_omni.git -b twrp-9.0
repo sync
git clone <this repo> device/samsung/coreprimevelte

# TWRP source fixes: pattern unlock on slow devices, vold-only FDE decryption,
# Android's factory reset formats /data (removes the encryption, like stock)
git -C bootable/recovery am ../../device/samsung/coreprimevelte/patches/bootable/recovery/*.patch

# TEE blobs (not in this repo), from the LineageOS 16.0 trees:
#   teec_sstd_ca     android_vendor_samsung_coreprimevelte  proprietary/bin/teec_sstd_ca
#   libtee_client.so android_hardware_marvell_libprebuilt  pxa1908/libtee_client/libtee_client.so
mkdir -p device/samsung/coreprimevelte/prebuilt/tee
cp <...>/teec_sstd_ca <...>/libtee_client.so device/samsung/coreprimevelte/prebuilt/tee/

. build/envsetup.sh
lunch omni_coreprimevelte-eng
mka recoveryimage
```

Flash `out/target/product/coreprimevelte/recovery.img` to the RECOVERY
partition (Odin as a tar, or `dd` from a running recovery).

## Device notes

- **5 MiB ramdisk limit.** The bootloader copies at most 5 MiB of ramdisk
  and silently truncates the rest; the kernel then has no init and the phone
  boots Android instead. `mkbootimg.mk` therefore packs a pruned copy of the
  recovery root (`prune_ramdisk.py`: unused libraries, extra languages,
  debug data) with LZMA and fails the build above the limit.
- **adb**: the 3.14 kernel's FunctionFS has no AIO, so
  `sys.usb.ffs.aio_compat` is set.
- **MTP** uses the kernel's legacy `f_mtp` gadget (`/dev/mtp_usb`).
- **Decryption** runs the installed system's vold, servicemanager,
  hwservicemanager and keymaster 3.0 service. The TEE secure-storage daemon
  (`teec_sstd_ca`) runs from the ramdisk, started once at boot: when stopped
  it hangs in the TEE driver and blocks every later keymaster call.
  TWRP's own FDE code can't use the Marvell keymaster and is skipped
  (`TW_CRYPTO_SYSTEM_VOLD_ONLY`, added by the patch).
- **Cold boot.** The TEE daemon is started 15 s after boot: started in the first
  seconds of a cold boot (power off, then Volume Up + Home + Power) it resets
  the phone without a log. A PIN entered in those 15 s may need a second try.
- `prebuilt/kernel` and `prebuilt/dt.img` come from the LineageOS 16.0 build
  for this phone (kernel source: android_kernel_samsung_coreprimevelte in the same
  GitHub account).
- The build writes the build machine's host name into `ro.build.host`
  (prop.default) and the kernel banner; the released image was built with the
  host name `localhost`.
- `tools/kmsglogger` is a debugging aid (an init wrapper that saves the
  kernel log to the end of the recovery partition); it is not part of
  normal builds.
