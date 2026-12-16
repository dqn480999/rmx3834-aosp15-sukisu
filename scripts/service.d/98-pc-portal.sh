#!/system/bin/sh
LOG=/data/local/tmp/pc_portal.log
exec >>"$LOG" 2>&1
echo "=== $(date) pc-portal boot start ==="
sleep 8
/data/adb/bin/pc-portal start local
echo "=== $(date) pc-portal boot done ==="
