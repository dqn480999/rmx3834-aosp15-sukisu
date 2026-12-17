#!/system/bin/sh
# Install/repair Kali tools + Wi-Fi/SDR/NFC/Bluetooth packages on phone.
# Run on phone as root (via adb shell or Termux root).
# Kali rootfs must already exist at /data/local/nhsystem/kali-arm64
# (install it via NetHunter app "Install Kali" / official NetHunter kalifs first).

R=/data/local/nhsystem/kali-arm64
BB=/data/adb/ksu/bin/busybox
[ -x "$BB" ] || BB=busybox
LOG=/data/local/tmp/setup_kali.log
exec >>"$LOG" 2>&1

echo "=== $(date) setup-kali-tools start ==="
if [ ! -d "$R/usr/bin" ]; then
  echo "ERROR: Kali rootfs not found at $R. Install Kali chroot via NetHunter first."
  exit 1
fi

# DNS via current LAN gateway
GW=$(ip route 2>/dev/null | awk '/^default/{print $3; exit}')
if [ -n "$GW" ]; then
  echo "nameserver $GW" > "$R/etc/resolv.conf"
  echo "resolv.conf -> $GW"
fi

# Copy adapterctl and kali-desktop helpers into Kali
mkdir -p "$R/usr/local/bin"
[ -f /data/adb/bin/adapterctl ] && cp /data/adb/bin/adapterctl "$R/usr/local/bin/adapterctl" && chmod 755 "$R/usr/local/bin/adapterctl"
[ -f /data/adb/bin/kali-desktop ] && cp /data/adb/bin/kali-desktop "$R/usr/local/bin/kali-desktop" && chmod 755 "$R/usr/local/bin/kali-desktop"
# GUI-десктоп XFCE для kali gui (если ещё не установлен)
"$BB" chroot "$R" /usr/bin/env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin HOME=/root DEBIAN_FRONTEND=noninteractive /bin/bash -c "dpkg -s x11vnc >/dev/null 2>&1 || apt-get install -y --no-install-recommends xfce4-terminal x11vnc xvfb novnc websockify dbus-x11 xterm"

PKGS="hcxtools hcxdumptool mdk4 macchanger tcpdump tshark hping3 nikto gobuster ffuf dirb dnsutils whois netcat-openbsd socat proxychains4 tor hydra john crunch whatweb smbclient enum4linux-ng dsniff ettercap-text-only responder impacket-scripts airgeddon hashcat seclists firmware-realtek firmware-atheros firmware-mediatek firmware-misc-nonfree wireless-regdb iw firmware-linux-free firmware-zd1211 rtl-433 rtl-sdr pcscd pcsc-tools libnfc-bin libnfc-examples mfoc mfcuk proxmark3 hackrf xfce4-terminal x11vnc xvfb novnc websockify dbus-x11 xterm"

echo "Installing packages: $PKGS"
"$BB" chroot "$R" /usr/bin/env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin HOME=/root DEBIAN_FRONTEND=noninteractive /bin/bash -c "apt-get update && apt-get install -y --no-install-recommends $PKGS && apt-get clean"

# Firmware overlay refresh from Kali /lib/firmware (Wi-Fi/BT)
FW=/data/adb/firmware_upper
if [ -d "$R/lib/firmware" ]; then
  mkdir -p "$FW/mediatek" "$FW/rtlwifi" "$FW/rtl_nic" "$FW/rtl_bt" "$FW/brcm" "$FW/zd1211"
  for f in mt7601u.bin mt7610u.bin mt7662u.bin mt7662u_rom_patch.bin mt7662.bin mt7662_rom_patch.bin; do
    [ -f "$R/lib/firmware/mediatek/$f" ] && cp -L "$R/lib/firmware/mediatek/$f" "$FW/mediatek/$f"
  done
  for f in htc_9271.fw htc_7010.fw rt2870.bin mt7601u.bin carl9170-1.fw regulatory.db regulatory.db.p7s; do
    [ -f "$R/lib/firmware/$f" ] && cp -L "$R/lib/firmware/$f" "$FW/$f"
  done
  [ -d "$R/lib/firmware/rtlwifi" ] && cp -aL "$R/lib/firmware/rtlwifi/." "$FW/rtlwifi/" 2>/dev/null
  [ -d "$R/lib/firmware/rtl_nic" ] && cp -aL "$R/lib/firmware/rtl_nic/." "$FW/rtl_nic/" 2>/dev/null
  [ -d "$R/lib/firmware/rtl_bt" ] && cp -aL "$R/lib/firmware/rtl_bt/." "$FW/rtl_bt/" 2>/dev/null
  [ -d "$R/lib/firmware/brcm" ] && cp -aL "$R/lib/firmware/brcm/." "$FW/brcm/" 2>/dev/null
  [ -d "$R/lib/firmware/zd1211" ] && cp -aL "$R/lib/firmware/zd1211/." "$FW/zd1211/" 2>/dev/null
fi

echo "=== $(date) setup-kali-tools done ==="
echo "Log: $LOG"
