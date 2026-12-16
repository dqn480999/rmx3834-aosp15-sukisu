#!/system/bin/sh
# Совместимость установки приложений: разрешить установку из браузеров/магазинов/файловых менеджеров,
# отключить верификатор пакетов, не ограничивать RuStore.
LOG=/data/local/tmp/install_compat.log
exec >>"$LOG" 2>&1
echo "=== $(date) install compat start ==="
settings put global package_verifier_enable 0
settings put global verifier_verify_adb_installs 0
settings put secure install_non_market_apps 1
# всем сторонним приложениям и ключевым установщикам/браузерам разрешаем "Установка неизвестных приложений"
for p in $(pm list packages -3 --user 0 2>/dev/null | sed 's/^package://') \
         com.android.chrome com.android.documentsui com.google.android.documentsui \
         com.google.android.packageinstaller com.android.packageinstaller \
         com.android.vending com.google.android.gms com.google.android.gsf \
         com.android.settings com.android.shell ru.vk.store org.fdroid.fdroid; do
  cmd appops set --user 0 "$p" REQUEST_INSTALL_PACKAGES allow >/dev/null 2>&1
done
am set-standby-bucket ru.vk.store active >/dev/null 2>&1
echo "=== $(date) install compat done ==="
