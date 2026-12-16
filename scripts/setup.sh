#!/usr/bin/env bash
# RMX3834 AOSP 15 ultimate setup script (run from PC with adb, phone booted & rooted)
# Usage: scripts/setup.sh [--flash-boot] [--with-kali] [--with-winlator] [--no-apps]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ADB="${ADB:-adb}"
FASTBOOT="${FASTBOOT:-fastboot}"
FLASH_BOOT=0
WITH_KALI=0
WITH_WINLATOR=0
WITH_APPS=1
WITH_LOCAL_APPS=1

for arg in "$@"; do
  case "$arg" in
    --flash-boot) FLASH_BOOT=1 ;;
    --with-kali) WITH_KALI=1 ;;
    --with-winlator) WITH_WINLATOR=1 ;;
    --no-apps) WITH_APPS=0 ;;
    --no-local-apps) WITH_LOCAL_APPS=0 ;;
    -h|--help) echo "Usage: $0 [--flash-boot] [--with-kali] [--with-winlator] [--no-apps] [--no-local-apps]"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

say() { printf '\n\033[1;36m== %s\033[0m\n' "$*"; }

wait_adb() {
  for i in $(seq 1 60); do
    [ "$("$ADB" get-state 2>/dev/null | tr -d '\r')" = "device" ] && return 0
    sleep 3
  done
  echo "ADB device not found" >&2; exit 1
}

ensure_root() {
  wait_adb
  if [ "$("$ADB" shell id -u 2>/dev/null | tr -d '\r')" != "0" ]; then
    "$ADB" root >/dev/null 2>&1 || true
    sleep 2
    wait_adb
  fi
  uid="$("$ADB" shell id -u 2>/dev/null | tr -d '\r')"
  [ "$uid" = "0" ] || { echo "Need root adb shell (uid=0); got uid=$uid. Use rooted userdebug kernel." >&2; exit 1; }
}

if [ "$FLASH_BOOT" = "1" ]; then
  say "Flashing perf kernel boot-enforcing.img via fastbootd"
  ensure_root
  "$ADB" shell 'sync; reboot fastboot' || true
  sleep 8
  for i in $(seq 1 30); do
    [ -n "$("$FASTBOOT" devices 2>/dev/null | tr -d '\r')" ] && break
    sleep 2
  done
  "$FASTBOOT" flash boot "$ROOT/boot/boot-enforcing.img"
  "$FASTBOOT" reboot
  sleep 8
  wait_adb
  for i in $(seq 1 60); do
    [ "$("$ADB" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ] && break
    sleep 3
  done
fi

ensure_root

say "Pushing kernel modules and firmware overlay"
"$ADB" shell 'rm -rf /data/adb/wifi_modules /data/adb/usb_modules /data/adb/firmware_upper; mkdir -p /data/adb/service.d /data/adb/bin'
"$ADB" push "$ROOT/modules/wifi" /data/adb/wifi_modules >/dev/null
"$ADB" push "$ROOT/modules/usb" /data/adb/usb_modules >/dev/null
"$ADB" push "$ROOT/firmware" /data/adb/firmware_upper >/dev/null
"$ADB" shell 'chmod 644 /data/adb/wifi_modules/*.ko /data/adb/usb_modules/*.ko; chown -R root:root /data/adb/wifi_modules /data/adb/usb_modules /data/adb/firmware_upper'

say "Pushing service.d scripts and tools"
for f in "$ROOT"/scripts/service.d/*.sh; do
  "$ADB" push "$f" /data/adb/service.d/ >/dev/null
done
for f in "$ROOT"/scripts/bin/*; do
  "$ADB" push "$f" /data/adb/bin/ >/dev/null
done
"$ADB" shell 'chmod 755 /data/adb/service.d/*.sh /data/adb/bin/*; chown root:root /data/adb/service.d/*.sh /data/adb/bin/*'

say "Applying developer/diagnostic settings and install compatibility"
"$ADB" shell '
  settings put global development_settings_enabled 1
  settings put global adb_enabled 1
  settings put global show_touches 1
  settings put global pointer_location 1
  settings put global stay_on_while_plugged_in 7
  settings put global bugreport_in_power_menu 1
  settings put global anr_show_background 1
  settings put global hide_error_dialogs 0
  settings put global verifier_verify_adb_installs 0
  settings put global enable_freeform_support 1
  settings put global force_resizable_activities 1
  settings put global package_verifier_enable 0
  settings put secure install_non_market_apps 1
  settings put global hidden_api_policy 1
  settings put global window_animation_scale 0.5
  settings put global transition_animation_scale 0.5
  settings put global animator_duration_scale 0.5
  cmd appops reset --user 0 ru.vk.store >/dev/null 2>&1 || true
  am set-standby-bucket ru.vk.store active >/dev/null 2>&1 || true
  for p in $(pm list packages -3 --user 0 2>/dev/null | sed "s/^package://") \
           com.android.chrome com.android.documentsui com.google.android.documentsui \
           com.google.android.packageinstaller com.android.packageinstaller \
           com.android.vending com.google.android.gms com.google.android.gsf \
           com.android.settings com.android.shell ru.vk.store org.fdroid.fdroid; do
    cmd appops set --user 0 "$p" REQUEST_INSTALL_PACKAGES allow >/dev/null 2>&1
  done
'

if [ "$WITH_APPS" = "1" ]; then
  say "Installing bundled helper/FOSS apps"
  for apk in "$ROOT"/apps/*.apk; do
    [ -f "$apk" ] || continue
    "$ADB" install -r "$apk" >/dev/null 2>&1 && echo "installed $(basename "$apk")" || echo "skip/failed $(basename "$apk")"
  done
fi

if [ "$WITH_LOCAL_APPS" = "1" ] && [ -d "$ROOT/apps-local" ]; then
  say "Installing ALL local APKs from apps-local (personal backup, including splits)"
  for dir in "$ROOT"/apps-local/*/; do
    [ -d "$dir" ] || continue
    pkg="$(basename "$dir")"
    [ "$pkg" = "com.rmx3834.oldapp" ] && continue
    mapfile -t apks < <(find "$dir" -maxdepth 1 -name '*.apk' | sort)
    [ "${#apks[@]}" -gt 0 ] || continue
    if [ "${#apks[@]}" -eq 1 ]; then
      "$ADB" install -r -g --bypass-low-target-sdk-block "${apks[0]}" >/dev/null 2>&1 || "$ADB" install -r -g "${apks[0]}" >/dev/null 2>&1 || { echo "FAILED $pkg"; continue; }
    else
      "$ADB" install-multiple -r -g --bypass-low-target-sdk-block "${apks[@]}" >/dev/null 2>&1 || "$ADB" install-multiple -r -g "${apks[@]}" >/dev/null 2>&1 || { echo "FAILED $pkg (splits)"; continue; }
    fi
    echo "installed $pkg (${#apks[@]} apk)"
    ts="$("$ADB" shell "dumpsys package $pkg 2>/dev/null | sed -n 's/.*targetSdk=\([0-9]*\).*/\1/p' | head -1" | tr -d '\r')"
    if [ -n "$ts" ] && [ "$ts" -lt 24 ] 2>/dev/null; then
      "$ADB" shell "/data/adb/bin/oldapp compat $pkg" >/dev/null 2>&1 || true
    fi
    "$ADB" shell "cmd appops set --user 0 $pkg REQUEST_INSTALL_PACKAGES allow >/dev/null 2>&1; am set-standby-bucket $pkg active >/dev/null 2>&1" || true
  done
fi

if [ "$WITH_WINLATOR" = "1" ]; then
  if [ ! -f "$ROOT/apps/Winlator_11.3.apk" ]; then
    echo "Downloading Winlator 11.3 (151 MB)..."
    curl -L --fail -o "$ROOT/apps/Winlator_11.3.apk" "https://github.com/brunodev85/winlator/releases/download/v11.3.0/Winlator_11.3.apk" || true
  fi
  if [ -f "$ROOT/apps/Winlator_11.3.apk" ]; then
    say "Installing Winlator"
    "$ADB" install -r "$ROOT/apps/Winlator_11.3.apk" >/dev/null && echo "installed Winlator 11.3" || echo "Winlator install failed"
  else
    echo "Winlator_11.3.apk not found (download failed); install manually from GitHub"
  fi
fi

if [ "$WITH_KALI" = "1" ]; then
  say "Installing Kali tools/firmware (Kali rootfs must already exist)"
  "$ADB" push "$ROOT/scripts/setup-kali-tools.sh" /data/local/tmp/setup-kali-tools.sh >/dev/null
  "$ADB" shell 'chmod 755 /data/local/tmp/setup-kali-tools.sh; /data/local/tmp/setup-kali-tools.sh'
fi

say "Installing PC helper (phone-ctl)"
mkdir -p "$HOME/.local/bin"
cp "$ROOT/scripts/pc/phone-ctl" "$HOME/.local/bin/phone-ctl"
chmod 755 "$HOME/.local/bin/phone-ctl"
if [ -d /data/local/nhsystem/kali-arm64 ] 2>/dev/null; then :; fi
"$ADB" shell 'if [ -d /data/local/nhsystem/kali-arm64 ]; then /data/adb/bin/pc-portal start local; fi' || true

say "Done"
cat <<'EOF'
Что дальше:
  1) Перезагрузи телефон: adb reboot  (тогда загрузятся все модули и firmware overlay).
  2) Открой любой APK из файлового менеджера/браузера/Telegram — выбери
     «OldApp Установщик» и нажми «Всегда» (один раз), чтобы старые APK
     ставились автоматически.
  3) С ПК: phone-ctl setup / phone-ctl connect (SSH-терминал в Kali),
     phone-ctl push/pull — передача файлов.
  4) Инструкции: docs/ в репозитории и /sdcard/NetHunter/ на телефоне.
EOF
