#!/system/bin/sh
MODDIR="${0%/*}"

# Non-blocking fallback for environments that do not trigger boot-completed.sh
(
  sleep 35
  LOCK="/data/local/tmp/.a36_boot_stamp"
  ZPID=$(pidof zygote64 2>/dev/null | awk '{print $1}')
  if [ -r "$LOCK" ] && [ "$(cat "$LOCK" 2>/dev/null)" = "${ZPID:-0}" ] && [ -n "$ZPID" ]; then
    exit 0
  fi
  sh "$MODDIR/boot-completed.sh"
) &
