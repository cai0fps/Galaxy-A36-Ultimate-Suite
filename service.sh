#!/system/bin/sh
MODDIR="${0%/*}"

# Wait for Android boot completion
i=0
while [ $i -lt 30 ]; do
  [ "$(getprop sys.boot_completed)" = "1" ] && break
  sleep 2
  i=$((i + 1))
done

# Wait an extra 18s so system_server / SystemUI finish LOCKED_BOOT_COMPLETED without ANR
sleep 18

sh "$MODDIR/apply_temp.sh" >/dev/null 2>&1 || true
