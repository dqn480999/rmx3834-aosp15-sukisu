#!/system/bin/sh
# SDR (RTL-SDR) и USB Bluetooth модули
LOG=/data/local/tmp/usb_tools.log
exec >>"$LOG" 2>&1
echo "=== $(date) usb tools start ==="
for m in i2c-mux dvb-core dvb_usb_v2 rtl2830 rtl2832 rtl2832_sdr r820t e4000 fc0012 fc0013 fc2580 msi001 dvb-usb-rtl28xxu btintel btrtl btusb; do
  nm=$(echo "$m" | tr '-' '_')
  if [ -f "/data/adb/usb_modules/$m.ko" ] && ! grep -q "^$nm " /proc/modules; then
    insmod "/data/adb/usb_modules/$m.ko" 2>/dev/null && echo "loaded $m" || echo "failed $m"
  fi
done
echo "=== $(date) usb tools done ==="
