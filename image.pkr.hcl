packer {
  required_plugins {
    virtualbox = {
      source  = "github.com/hashicorp/virtualbox"
      version = "~> 1"
    }
    vmware = {
      source  = "github.com/hashicorp/vmware"
      version = "~> 2"
    }
  }
}

variable "hypervisor" {
  type        = string
  default     = "virtualbox"
  description = "virtualbox for x86 builds, vmware for arm"

  validation {
    condition     = contains(["virtualbox", "vmware"], var.hypervisor)
    error_message = "The hypervisor value must be virtualbox or vmware."
  }
}

locals {
  arm_iso_url        = "https://cdimage.ubuntu.com/releases/22.04/release/ubuntu-22.04.5-live-server-arm64.iso"
  arm_iso_checksum   = "eafec62cfe760c30cac43f446463e628fada468c2de2f14e0e2bc27295187505"
  arm_http_directory = "./http-arm64"
  arm_boot_wait      = "10s"
  arm_boot_command = [
    "<wait10><esc><wait>",
    "c<wait>",
    "linux /casper/vmlinuz <wait>",
    "autoinstall quiet fsck.mode=skip <wait>",
    "net.ifnames=0 biosdevname=0 systemd.unified_cgroup_hierarchy=0 <wait>",
    "ds=\"nocloud-net;s=http://{{.HTTPIP}}:{{.HTTPPort}}/\" <wait>",
    "---<enter><wait>",
    "initrd /casper/initrd<enter><wait>",
    "boot<enter>"
  ]
  build_source = (
    var.hypervisor == "vmware" ? "source.vmware-iso.tinytapeout_analog_vm_fusion" :
    "source.virtualbox-iso.tinytapeout_analog_vm"
  )
}

source "virtualbox-iso" "tinytapeout_analog_vm" {
  format  = "ova"
  vm_name = "tinytapeout_analog_vm"
  boot_command = [
    "<wait5>c<wait>",
    "set gfxpayload=keep<enter><wait>",
    "linux /casper/vmlinuz <wait>",
    "autoinstall quiet fsck.mode=skip <wait>",
    "net.ifnames=0 biosdevname=0 systemd.unified_cgroup_hierarchy=0 <wait>",
    "ds=\"nocloud-net;s=http://{{.HTTPIP}}:{{.HTTPPort}}/\" <wait>",
    "---<enter><wait>",
    "initrd /casper/initrd<enter><wait>",
    "boot<wait><enter><enter>"
  ]
  boot_wait              = "1s"
  cpus                   = 4
  disk_size              = 32768
  guest_os_type          = "Ubuntu_64"
  headless               = true
  http_directory         = "./http"
  iso_checksum           = "a4acfda10b18da50e2ec50ccaf860d7f20b389df8765611142305c0e911d16fd"
  iso_url                = "https://old-releases.ubuntu.com/releases/22.04/ubuntu-22.04.3-live-server-amd64.iso"
  guest_additions_url    = "https://download.virtualbox.org/virtualbox/7.0.14/VBoxGuestAdditions_7.0.14.iso"
  guest_additions_sha256 = "0efbcb9bf4722cb19292ae00eba29587432e918d3b1f70905deb70f7cf78e8ce"
  memory                 = 8192
  gfx_controller         = "vmsvga"
  gfx_vram_size          = 128
  gfx_accelerate_3d      = true
  shutdown_command       = "sudo shutdown -h now"
  ssh_password           = "magic"
  ssh_port               = 22
  ssh_read_write_timeout = "600s"
  ssh_timeout            = "120m"
  ssh_username           = "ttuser"
  vboxmanage = [
    ["modifyvm", "{{ .Name }}", "--cpu-profile", "host"],
  ]
  vrdp_bind_address = "0.0.0.0"
  vrdp_port_max     = 6000
  vrdp_port_min     = 5900
}

# arm64 image for VMware Fusion. open-vm-tools comes from the autoinstall
# package list.
source "vmware-iso" "tinytapeout_analog_vm_fusion" {
  vm_name              = "tinytapeout_analog_vm_arm64_fusion"
  guest_os_type        = "arm-ubuntu-64"
  version              = 21
  firmware             = "efi"
  disk_adapter_type    = "nvme"
  cdrom_adapter_type   = "sata"
  network              = "nat"
  network_adapter_type = "e1000e"
  usb                  = true
  boot_command         = local.arm_boot_command
  boot_wait            = local.arm_boot_wait
  cpus                 = 4
  disk_size            = 32768
  headless             = true
  http_directory       = local.arm_http_directory
  iso_checksum         = local.arm_iso_checksum
  iso_url              = local.arm_iso_url
  memory               = 8192
  shutdown_command     = "sudo shutdown -h now"
  ssh_password         = "magic"
  ssh_port             = 22
  ssh_timeout          = "120m"
  ssh_username         = "ttuser"
  vmx_data = {
    "architecture"            = "arm64"
    "uefi.secureBoot.enabled" = "FALSE"
    "usb_xhci.present"        = "TRUE"
    "sata0:0.present"         = "FALSE"
    "sata0:0.startConnected"  = "FALSE"
  }
}

build {
  sources = [local.build_source]

  provisioner "shell" {
    inline = [
      "sudo apt-get update",
      "sudo apt-get upgrade -y",
      "sudo apt-get install -y ubuntu-desktop-minimal",
      "sudo apt-get remove -y --autoremove gnome-initial-setup",
      "mkdir -p /home/ttuser/Pictures"
    ]
  }

  provisioner "file" {
    source      = "vminfo.json"
    destination = "/home/ttuser/vminfo.json"
  }

  provisioner "file" {
    source = "assets/ttwallpaper.png"
    destination = "/home/ttuser/Pictures/ttwallpaper.png"
  }

  provisioner "shell" {
    env = {
      PDK_ROOT        = "/home/ttuser/pdk"
      PDK_VERSION     = "bdc9412b3e468c102d01b7cf6337be06ec6e9c9a"
      KLAYOUT_VERSION = "0.30.3"
      MAGIC_VERSION   = "8.3.576"
      NETGEN_VERSION  = "1.5.270"
      OPENLANE_TAG    = "2024.05.09"
      VERILATOR_VERSION = "v5.024"
      NGSPICE_VERSION = "44"
      XSCHEM_VERSION  = "e55c8294c2a89c4a6f45923abd5e20c40e4ffe86"
    }
    scripts = [
      "scripts/install_virtualbox_tools.sh",
      "scripts/install_open_vm_tools.sh",
      "scripts/install_pdk.sh",
      "scripts/install_openlane.sh",
      "scripts/install_verilator.sh",
      "scripts/install_klayout.sh",
      "scripts/install_magic.sh",
      "scripts/install_netgen.sh",
      "scripts/install_ngspice.sh",
      "scripts/install_xschem.sh",
      "scripts/install_gaw.sh",
      "scripts/terminal_icon.sh",
      "scripts/set_wallpaper.sh",
    ]
  }
}
