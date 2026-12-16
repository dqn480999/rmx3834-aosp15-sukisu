#!/system/bin/sh
# Persistent developer diagnostics: larger logd ring buffers (4 MiB each)
LOG=/data/local/tmp/dev_tools.log
exec >>"$LOG" 2>&1
echo "=== $(date) dev tools start ==="
logcat -G 4M 2>/dev/null && echo "logd buffers set to 4M"
echo "=== $(date) dev tools done ==="
