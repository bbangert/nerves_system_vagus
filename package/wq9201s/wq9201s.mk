################################################################################
#
# wq9201s — WuQi WQ9201S SDIO WiFi / UART Bluetooth driver + firmware
#
################################################################################

# Seeed's deb_source branch, release 2.2.3.94-3. The three upstream
# wq9201s-* fix branches are already merged into this commit.
WQ9201S_VERSION = 7830aac0f0f94140d30f12094a7dc140b8c07dfd
WQ9201S_SITE = $(call github,Seeed-Studio,seeed_armbian_extension,$(WQ9201S_VERSION))
WQ9201S_DKMS_DIR = wq9201s-wifi-bt-dkms

# Source headers say GPL v2 without "or later" (only debian/copyright adds
# it), so claim only GPL-2.0. The firmware binaries and the settings file are WuQi
# proprietary, shipped in the image under Seeed's vendor permission, so
# legal-info's redistribution default (YES) stays.
WQ9201S_LICENSE = GPL-2.0 (driver), proprietary (firmware)
WQ9201S_LICENSE_FILES = $(WQ9201S_DKMS_DIR)/debian/copyright

WQ9201S_MODULE_SUBDIRS = $(WQ9201S_DKMS_DIR)/src/wifi/rwnx_drv

# The Makefile defaults to building SDIO, USB and PCIe into the one module;
# the chip sits on SDIO only, and the other two just add dead code.
WQ9201S_MODULE_MAKE_OPTS = \
	CONFIG_WQ_WLAN_PCIE=n \
	CONFIG_WQ_WLAN_USB=n

# The driver requests every file by bare name, so they all live directly in
# /lib/firmware. The settings file comes from configs/, the one Seeed ships
# on this board, not from the source tree's copy. Both set fw_sys=5 (BT
# firmware download); configs/ differs in ant_mode=2 and coex_ant_mode=2
# (the source copy has 0), max_support_ba_bitmap=256, and quieter
# wq_dbg_lv/stats_dump_interval.
define WQ9201S_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/lib/firmware
	$(INSTALL) -m 0644 $(@D)/$(WQ9201S_DKMS_DIR)/firmwares/*.bin \
		$(TARGET_DIR)/lib/firmware/
	$(INSTALL) -m 0644 $(@D)/$(WQ9201S_DKMS_DIR)/configs/wq_wlan_settings.ini \
		$(TARGET_DIR)/lib/firmware/
endef

$(eval $(kernel-module))
$(eval $(generic-package))
