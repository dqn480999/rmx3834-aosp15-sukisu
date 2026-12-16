#!/system/bin/sh
# Persistent tuning for Realme Note 50 (RMX3834) with KernelSU/SukiSU + SUSFS
LOG=/data/local/tmp/optimize.log
exec >>"$LOG" 2>&1
echo "=== $(date) apply (uid=$(id -u)) ==="
# Android CLI wrappers (content/pm/settings) need the shell environment; KernelSU service.d has a minimal env.
export ANDROID_ROOT=/system
export ANDROID_DATA=/data
export ANDROID_ART_ROOT=/apex/com.android.art
export ANDROID_I18N_ROOT=/apex/com.android.i18n
export ANDROID_TZDATA_ROOT=/apex/com.android.tzdata
export EXTERNAL_STORAGE=/storage/self/primary
export ANDROID_STORAGE=/storage
export ASEC_MOUNTPOINT=/mnt/asec
export PATH=/product/bin:/apex/com.android.runtime/bin:/apex/com.android.art/bin:/system_ext/bin:/system/bin:/system/xbin:/odm/bin:/vendor/bin:/vendor/xbin:/data/adb/ksu/bin
export BOOTCLASSPATH=/apex/com.android.art/javalib/core-oj.jar:/apex/com.android.art/javalib/core-libart.jar:/apex/com.android.art/javalib/okhttp.jar:/apex/com.android.art/javalib/bouncycastle.jar:/apex/com.android.art/javalib/apache-xml.jar:/system/framework/framework.jar:/system/framework/framework-graphics.jar:/system/framework/framework-location.jar:/system/framework/ext.jar:/system/framework/telephony-common.jar:/system/framework/voip-common.jar:/system/framework/ims-common.jar:/system/framework/framework-nfc.jar:/system/framework/radio_interactor_common.jar:/system/framework/unisoc_ims_common.jar:/system_ext/framework/unisoc-framework.jar:/system_ext/framework/unipnp-framework.jar:/system_ext/framework/ultra-framework.jar:/apex/com.android.i18n/javalib/core-icu4j.jar:/apex/com.android.adservices/javalib/framework-adservices.jar:/apex/com.android.adservices/javalib/framework-sdksandbox.jar:/apex/com.android.appsearch/javalib/framework-appsearch.jar:/apex/com.android.btservices/javalib/framework-bluetooth.jar:/apex/com.android.configinfrastructure/javalib/framework-configinfrastructure.jar:/apex/com.android.conscrypt/javalib/conscrypt.jar:/apex/com.android.devicelock/javalib/framework-devicelock.jar:/apex/com.android.healthfitness/javalib/framework-healthfitness.jar:/apex/com.android.ipsec/javalib/android.net.ipsec.ike.jar:/apex/com.android.media/javalib/updatable-media.jar:/apex/com.android.mediaprovider/javalib/framework-mediaprovider.jar:/apex/com.android.mediaprovider/javalib/framework-pdf.jar:/apex/com.android.mediaprovider/javalib/framework-pdf-v.jar:/apex/com.android.mediaprovider/javalib/framework-photopicker.jar:/apex/com.android.ondevicepersonalization/javalib/framework-ondevicepersonalization.jar:/apex/com.android.os.statsd/javalib/framework-statsd.jar:/apex/com.android.permission/javalib/framework-permission.jar:/apex/com.android.permission/javalib/framework-permission-s.jar:/apex/com.android.profiling/javalib/framework-profiling.jar:/apex/com.android.scheduling/javalib/framework-scheduling.jar:/apex/com.android.sdkext/javalib/framework-sdkextensions.jar:/apex/com.android.tethering/javalib/framework-connectivity.jar:/apex/com.android.tethering/javalib/framework-connectivity-t.jar:/apex/com.android.tethering/javalib/framework-tethering.jar:/apex/com.android.uwb/javalib/framework-uwb.jar:/apex/com.android.virt/javalib/framework-virtualization.jar:/apex/com.android.wifi/javalib/framework-wifi.jar
export DEX2OATBOOTCLASSPATH=/apex/com.android.art/javalib/core-oj.jar:/apex/com.android.art/javalib/core-libart.jar:/apex/com.android.art/javalib/okhttp.jar:/apex/com.android.art/javalib/bouncycastle.jar:/apex/com.android.art/javalib/apache-xml.jar:/system/framework/framework.jar:/system/framework/framework-graphics.jar:/system/framework/framework-location.jar:/system/framework/ext.jar:/system/framework/telephony-common.jar:/system/framework/voip-common.jar:/system/framework/ims-common.jar:/system/framework/framework-nfc.jar:/system/framework/radio_interactor_common.jar:/system/framework/unisoc_ims_common.jar:/system_ext/framework/unisoc-framework.jar:/system_ext/framework/unipnp-framework.jar:/system_ext/framework/ultra-framework.jar:/apex/com.android.i18n/javalib/core-icu4j.jar

# Capture real boot logs of this boot (kernel dmesg + Android events)
dmesg > /data/local/tmp/boot_dmesg_current.txt 2>/dev/null
logcat -b events -d > /data/local/tmp/boot_events_current.txt 2>/dev/null
chmod 644 /data/local/tmp/boot_dmesg_current.txt /data/local/tmp/boot_events_current.txt 2>/dev/null

run_android() {
  _bin="$1"; shift
  nsenter -t 1 -m -- env -i PATH="$PATH" ANDROID_ROOT=/system ANDROID_DATA=/data ANDROID_ART_ROOT=/apex/com.android.art ANDROID_I18N_ROOT=/apex/com.android.i18n ANDROID_TZDATA_ROOT=/apex/com.android.tzdata ANDROID_STORAGE=/storage ASEC_MOUNTPOINT=/mnt/asec EXTERNAL_STORAGE=/storage/self/primary EMULATED_STORAGE=/storage/self/emulated PHYSICAL_STORAGE=/storage/sdcard1 USBDISK_STORAGE=/storage/usbdisk ANDROID_ASSETS=/system/app ANDROID_BOOTLOGO=1 TMPDIR=/data/local/tmp HOME=/ USER=root SHELL=/bin/sh BOOTCLASSPATH="$BOOTCLASSPATH" DEX2OATBOOTCLASSPATH="$DEX2OATBOOTCLASSPATH" "/system/bin/$_bin" "$@"
}

# --- CPU: performance governor on both clusters (max 1.82 GHz) ---
for p in /sys/devices/system/cpu/cpufreq/policy0 /sys/devices/system/cpu/cpufreq/policy6; do
  [ -d "$p" ] && echo performance > "$p/scaling_governor"
done

# --- GPU: performance governor (max 650 MHz) ---
[ -d /sys/class/devfreq/23100000.gpu ] && echo performance > /sys/class/devfreq/23100000.gpu/governor

# --- MGLRU: multi-generational LRU for faster/smoother memory reclaim ---
# MGLRU disabled: this 5.15 backport crashes under memory pressure (panic in shrink_lruvec/kfree)
[ -w /sys/kernel/mm/lru_gen/enabled ] && echo 0 > /sys/kernel/mm/lru_gen/enabled 2>/dev/null

# --- I/O ---
echo 512 > /sys/block/mmcblk0/queue/read_ahead_kb
echo 2 > /sys/block/mmcblk0/queue/rq_affinity 2>/dev/null
echo 0 > /sys/block/mmcblk0/queue/iostats 2>/dev/null

# --- VM ---
echo 100 > /proc/sys/vm/swappiness 2>/dev/null
echo 20 > /proc/sys/vm/dirty_ratio 2>/dev/null
echo 5 > /proc/sys/vm/dirty_background_ratio 2>/dev/null

# --- RAM Expansion off ---
setprop persist.sys.oplus.nandswap false 2>/dev/null

# --- Keep OTA / app-market updaters off ---
run_android settings put secure setting_app_market_system_app_updater_switch 0 2>/dev/null
run_android settings put global can_update_at_night 0 2>/dev/null
run_android settings put global oppo_ota_patch 0 2>/dev/null

# --- Drop default Google Assistant voice binding (saves RAM; Google app still opens manually) ---
run_android settings delete secure voice_interaction_service >/dev/null 2>&1
run_android settings delete secure assistant >/dev/null 2>&1

# --- Snappier UI: animations at 0.5x, force 90 Hz where supported ---
run_android settings put global window_animation_scale 0.5 2>/dev/null
run_android settings put global transition_animation_scale 0.5 2>/dev/null
run_android settings put global animator_duration_scale 0.5 2>/dev/null
run_android settings put system peak_refresh_rate 90 2>/dev/null
run_android settings put system min_refresh_rate 90 2>/dev/null

# --- Multitasking: stock cached-app freezer + compaction, higher cached-process limit ---
run_android settings delete global activity_manager_constants >/dev/null 2>&1
run_android settings put global cached_apps_freezer enabled >/dev/null 2>&1
run_android cmd device_config put activity_manager use_compaction true >/dev/null 2>&1
run_android cmd device_config override activity_manager max_cached_processes 32 >/dev/null 2>&1
run_android cmd device_config put activity_manager max_cached_processes 32 >/dev/null 2>&1

# --- Multitasking: keep all third-party apps in the active bucket ---
apply_buckets() {
  for p in $(run_android pm list packages -3 --user 0 2>/dev/null | sed 's/^package://'); do
    [ "$p" = "com.sukisu.nova" ] && continue
    run_android am set-standby-bucket "$p" active >/dev/null 2>&1
  done
}
apply_buckets

# --- Re-apply after Oplus init settles (may reset read_ahead/settings/buckets) ---
(
  sleep 35
  echo 512 > /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null
  run_android settings put global cached_apps_freezer enabled >/dev/null 2>&1
  run_android cmd device_config override activity_manager max_cached_processes 32 >/dev/null 2>&1
  run_android cmd device_config put activity_manager max_cached_processes 32 >/dev/null 2>&1
  apply_buckets
  echo 100 > /proc/sys/vm/swappiness 2>/dev/null
  [ -w /sys/kernel/mm/lru_gen/enabled ] && echo 0 > /sys/kernel/mm/lru_gen/enabled 2>/dev/null
  echo "$(date) delayed: ra=$(cat /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null) swappiness=$(cat /proc/sys/vm/swappiness 2>/dev/null) max_cached=$(device_config get activity_manager max_cached_processes 2>/dev/null)"
) >>"$LOG" 2>&1 &

echo "tuning: cpu0=$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_governor 2>/dev/null)@$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq 2>/dev/null) cpu6=$(cat /sys/devices/system/cpu/cpufreq/policy6/scaling_governor 2>/dev/null)@$(cat /sys/devices/system/cpu/cpufreq/policy6/scaling_cur_freq 2>/dev/null) gpu=$(cat /sys/class/devfreq/23100000.gpu/governor 2>/dev/null)@$(cat /sys/class/devfreq/23100000.gpu/cur_freq 2>/dev/null) ra=$(cat /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null) swappiness=$(cat /proc/sys/vm/swappiness 2>/dev/null)"

echo "=== done $(date) ==="
