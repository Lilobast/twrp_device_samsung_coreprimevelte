# Marvell PXA1908 recovery image: uImage kernel + separate dt.img, packed with
# the Marvell mkbootimg (--unknown / --seandroidenforce header fields).
#
# The bootloader copies at most 5 MiB of ramdisk (0x03b00000-0x04000000) and
# silently truncates the rest ("Initramfs unpacking failed: unexpected EOF",
# then no init and a reboot into Android). The recovery root is therefore
# pruned into a copy (prune_ramdisk.py), packed with lzma -9e, and size-checked.
MKBOOTIMG_PXA := $(DEVICE_PATH)/prebuilt/mkbootimg_pxa
PXA_RAMDISK_MAX := 5242880
PXA_OBJCOPY := prebuilts/gcc/$(HOST_PREBUILT_TAG)/arm/arm-linux-androideabi-4.9/bin/arm-linux-androideabi-objcopy
RECOVERY_PRUNED_ROOT := $(PRODUCT_OUT)/recovery_pruned
RECOVERY_PRUNED_RAMDISK := $(PRODUCT_OUT)/ramdisk-recovery-pruned.img

$(INSTALLED_DTIMAGE_TARGET): $(DEVICE_PATH)/prebuilt/dt.img
	$(hide) mkdir -p $(dir $@) && cp $< $@

$(INSTALLED_RECOVERYIMAGE_TARGET): $(MKBOOTIMG_PXA) $(MKBOOTFS) $(MINIGZIP) $(recovery_ramdisk) $(recovery_kernel) $(RECOVERYIMAGE_EXTRA_DEPS) $(DEVICE_PATH)/prune_ramdisk.py
	@echo "----- Pruning the recovery ramdisk ------"
	$(hide) python3 $(DEVICE_PATH)/prune_ramdisk.py $(RECOVERY_PRUNED_ROOT) --src=$(TARGET_RECOVERY_ROOT_OUT) --objcopy=$(PXA_OBJCOPY) | tail -1
	$(hide) $(MKBOOTFS) -d $(TARGET_OUT) $(RECOVERY_PRUNED_ROOT) | xz --format=lzma -9e > $(RECOVERY_PRUNED_RAMDISK)
	$(hide) size=$$(stat -c %s $(RECOVERY_PRUNED_RAMDISK)); echo "Recovery ramdisk: $$size bytes (bootloader limit $(PXA_RAMDISK_MAX))"; \
		if [ $$size -gt $(PXA_RAMDISK_MAX) ]; then echo "error: recovery ramdisk too large for the bootloader"; exit 1; fi
	@echo "----- Making recovery image ------"
	$(hide) $(MKBOOTIMG_PXA) $(INTERNAL_RECOVERYIMAGE_ARGS) $(BOARD_MKBOOTIMG_ARGS) --ramdisk $(RECOVERY_PRUNED_RAMDISK) --output $@
	$(hide) $(call assert-max-image-size,$@,$(BOARD_RECOVERYIMAGE_PARTITION_SIZE),raw)
	@echo "Made recovery image: $@"

# The recovery ramdisk rule depends on boot.img; build it the same way (never flashed)
$(INSTALLED_BOOTIMAGE_TARGET): $(MKBOOTIMG_PXA) $(INTERNAL_BOOTIMAGE_FILES) $(BOOTIMAGE_EXTRA_DEPS)
	$(hide) $(MKBOOTIMG_PXA) $(INTERNAL_BOOTIMAGE_ARGS) $(BOARD_MKBOOTIMG_ARGS) --output $@
