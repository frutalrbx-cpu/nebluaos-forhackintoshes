#!/usr/bin/env bash
# Build Nebula OS: a space-themed Debian live ISO.
# Run on Debian/Ubuntu as root:  sudo ./build-nebula-os.sh
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Run as root."; exit 1; }
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK=/opt/nebula-build

apt-get update
apt-get install -y live-build debootstrap squashfs-tools xorriso debian-archive-keyring

mkdir -p "$WORK" && cd "$WORK"

lb config \
  --distribution bookworm \
  --architectures amd64 \
  --debian-installer none \
  --iso-application "Nebula OS" \
  --iso-volume "NEBULA" \
  --bootappend-live "boot=live components quiet splash" \
  --archive-areas "main contrib non-free non-free-firmware"

# --- Packages: lightweight desktop + space-y goodies ---
mkdir -p config/package-lists
cat > config/package-lists/nebula.list.chroot <<'EOF'
xfce4
xfce4-terminal
lightdm
firefox-esr
network-manager-gnome
neofetch
cmatrix
figlet
lolcat
stellarium
celestia
curl
git
sudo
calamares
calamares-settings-debian
grub-efi-amd64
efibootmgr
os-prober
ntfs-3g
exfatprogs
firmware-linux
firmware-iwlwifi
firmware-realtek
firmware-atheros
firmware-misc-nonfree
broadcom-sta-dkms
linux-headers-amd64
xserver-xorg-input-libinput
mesa-vulkan-drivers
i965-va-driver
intel-gpu-tools
tlp
thermald
EOF

# Dual-boot friendly: let GRUB detect macOS/OpenCore, and keep the clock
# in local time so Linux and macOS don't fight over the RTC.
mkdir -p config/includes.chroot/etc/default
echo 'GRUB_DISABLE_OS_PROBER=false' > config/includes.chroot/etc/default/grub.d-nebula
mkdir -p config/hooks/live
cat > config/hooks/live/0100-localtime.hook.chroot <<'EOF'
#!/bin/sh
timedatectl set-local-rtc 1 --adjust-system-clock 2>/dev/null || true
printf '0.0 0 0.0\n0\nLOCAL\n' > /etc/adjtime
EOF
chmod +x config/hooks/live/0100-localtime.hook.chroot

# --- Branding & files baked into the system ---
INC=config/includes.chroot
mkdir -p $INC/usr/local/bin $INC/etc

install -m 755 "$HERE/orbit" $INC/usr/local/bin/orbit

cat > $INC/etc/os-release <<'EOF'
PRETTY_NAME="Nebula OS 1.0 (Event Horizon)"
NAME="Nebula OS"
VERSION_ID="1.0"
VERSION="1.0 (Event Horizon)"
ID=nebula
ID_LIKE=debian
HOME_URL="https://example.com/nebula"
EOF

cat > $INC/etc/motd <<'EOF'

        .     *      ✦        .   *
    *     N E B U L A   O S      .
      .   ✦   mission control   *
   Try:  orbit scan <thing>  |  orbit warp

EOF

echo "nebula" > $INC/etc/hostname

mkdir -p $INC/etc/skel
cat >> $INC/etc/skel/.bashrc <<'EOF'
alias launch='orbit launch'
alias neofetch='neofetch --ascii_distro debian'
PS1='\[\e[1;35m\]✦ \u@nebula\[\e[0m\]:\[\e[1;36m\]\w\[\e[0m\] 🚀 '
EOF

lb build
echo "Done! ISO is in $WORK (live-image-amd64.hybrid.iso). Test it in VirtualBox or QEMU."
