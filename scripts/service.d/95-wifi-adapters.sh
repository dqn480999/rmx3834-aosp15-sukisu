#!/system/bin/sh
LOG=/data/local/tmp/wifi_adapters.log
exec >>"$LOG" 2>&1
echo "=== $(date) wifi adapters start ==="
if [ -d /data/adb/firmware_upper ] && ! grep -q " /vendor/firmware " /proc/self/mountinfo; then
  rm -rf /dev/fw_upper /dev/fw_work
  mkdir -p /dev/fw_upper /dev/fw_work
  cp -a /data/adb/firmware_upper/. /dev/fw_upper/ 2>/dev/null
  mount -t overlay overlay -o lowerdir=/vendor/firmware,upperdir=/dev/fw_upper,workdir=/dev/fw_work /vendor/firmware
  echo "firmware overlay rc=$?"
fi
# order matters: mac80211 first, then drivers. mac80211_hwsim is NOT auto-loaded (test helper only).
for m in mac80211 usbserial usb_wwan ch341 cp210x ftdi_sio pl2303 option eeprom_93cx6 \
         ath ath9k_hw ath9k_common ath9k_htc carl9170 mt7601u \
         rt2x00lib rt2x00usb rt2800lib rt2800usb rtl8187 rtl8xxxu zd1211rw \
         mt76 mt76-usb mt76x02-lib mt76x02-usb mt76x0-common mt76x0u mt76x2-common mt76x2u \
         88XXau 8188eu 8821cu 88x2bu; do
  nm=$(echo "$m" | tr '-' '_')
  if [ -f "/data/adb/wifi_modules/$m.ko" ] && ! grep -q "^$nm " /proc/modules; then
    insmod "/data/adb/wifi_modules/$m.ko" 2>/dev/null && echo "loaded $m" || echo "failed $m"
  fi
done
echo "=== $(date) wifi adapters done ==="
