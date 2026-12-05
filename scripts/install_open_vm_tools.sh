#!/bin/sh

set -e

if [ "$(systemd-detect-virt 2>/dev/null || true)" != "vmware" ]; then
  exit 0
fi

# The autoinstall image already includes open-vm-tools. The desktop package
# adds clipboard and display integration for Fusion.
sudo apt-get install -y open-vm-tools-desktop

# Ubuntu 22.04's 5.15 vmwgfx leaves the firmware framebuffer on the SVGA
# PCI BAR and then fails to claim it, so Fusion stays on the EFI stub.
# The 22.04 HWE kernel removes that reservation before vmwgfx probes.
sudo apt-get install -y linux-generic-hwe-22.04
sudo rm -f /etc/modules-load.d/simpledrm.conf
