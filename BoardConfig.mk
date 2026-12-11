# TWRP for the Samsung Galaxy Core Prime VE LTE (SM-G361F, Marvell PXA1908)
DEVICE_PATH := device/samsung/coreprimevelte

# Platform (32-bit userspace on an arm64 kernel)
TARGET_ARCH := arm
TARGET_ARCH_VARIANT := armv7-a-neon
TARGET_CPU_ABI := armeabi-v7a
TARGET_CPU_ABI2 := armeabi
TARGET_CPU_VARIANT := cortex-a53
TARGET_USES_64_BIT_BINDER := true
TARGET_BOARD_PLATFORM := mrvl
TARGET_BOOTLOADER_BOARD_NAME := mrvl
TARGET_NO_BOOTLOADER := true
BOARD_VENDOR := samsung

# Kernel: prebuilt uImage + dt.img from the LineageOS 16.0 build
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/kernel
BOARD_KERNEL_BASE := 0x10000000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_KERNEL_CMDLINE :=
BOARD_KERNEL_SEPARATED_DT := true
BOARD_MKBOOTIMG_ARGS := --unknown 0x3000000 --tags_offset 0x00000100 --seandroidenforce
BOARD_CUSTOM_BOOTIMG_MK := $(DEVICE_PATH)/mkbootimg.mk
LZMA_RAMDISK_TARGETS := recovery

# Partitions
BOARD_BOOTIMAGE_PARTITION_SIZE     := 16777216
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 16777216
BOARD_SYSTEMIMAGE_PARTITION_SIZE   := 1932525568
BOARD_USERDATAIMAGE_PARTITION_SIZE := 5518655488
BOARD_CACHEIMAGE_PARTITION_SIZE    := 209715200
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE  := ext4
BOARD_FLASH_BLOCK_SIZE             := 131072
TARGET_USERIMAGES_USE_EXT4 := true

# Recovery
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery.fstab
BOARD_HAS_NO_SELECT_BUTTON := true
BOARD_SUPPRESS_SECURE_ERASE := true
RECOVERY_SDCARD_ON_DATA := true
BOARD_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy

# TWRP
TW_THEME := portrait_hdpi
TW_FBIOPAN := true
TW_HAS_DOWNLOAD_MODE := true
TW_NO_REBOOT_BOOTLOADER := true
TW_BRIGHTNESS_PATH := "/sys/class/backlight/panel/brightness"
TW_MAX_BRIGHTNESS := 255
TW_DEFAULT_BRIGHTNESS := 160
TW_EXCLUDE_MTP := true
TW_EXCLUDE_TWRPAPP := true
TW_EXCLUDE_PYTHON := true
TW_EXCLUDE_NANO := true
TW_EXCLUDE_BASH := true
TW_EXCLUDE_TZDATA := true
TW_USE_TOOLBOX := true
TW_EXTRA_LANGUAGES := false
TARGET_RECOVERY_QCOM_RTC_FIX := false

# Decryption (Android 9 FDE): run the phone's own vold, keymaster 3.0 HAL and the
# Marvell TEE storage daemon from /system, with the SSTD partition mounted
TW_INCLUDE_CRYPTO := true
TW_CRYPTO_USE_SYSTEM_VOLD := servicemanager hwservicemanager keymaster-3-0
# TWRP's own FDE code can't use the Marvell keymaster: go straight to system vold
TW_CRYPTO_SYSTEM_VOLD_ONLY := true

PLATFORM_SECURITY_PATCH := 2099-12-31

# Match the keymaster OS version / patch level to the installed system before
# vold runs, so the footer key is never treated as needing an upgrade
TW_INCLUDE_LIBRESETPROP := true

# TEE storage daemon runs from the ramdisk: when started from /system it can
# hang in the TEE driver on stop and keep /system busy (zip installs then
# can't mount /system and addon.d backups such as GApps are lost)
TW_RECOVERY_ADDITIONAL_RELINK_FILES := $(DEVICE_PATH)/prebuilt/tee/teec_sstd_ca $(DEVICE_PATH)/prebuilt/tee/libtee_client.so
