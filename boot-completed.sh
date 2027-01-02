#!/system/bin/sh
MODDIR="${0%/*}"
LOG="/data/local/tmp/z_a36_suite.log"
LOCK="/data/local/tmp/.a36_boot_stamp"

# Run asynchronously so ksud boot-completed is never blocked
(
  # Deduplicate against service.sh fallback within the same boot/soft-reboot
  ZPID=$(pidof zygote64 2>/dev/null | awk '{print $1}')
  STAMP="${ZPID:-0}"
  if [ -r "$LOCK" ] && [ "$(cat "$LOCK" 2>/dev/null)" = "$STAMP" ] && [ "$STAMP" != "0" ]; then
    exit 0
  fi
  echo "$STAMP" > "$LOCK" 2>/dev/null || true

  # Wait until SystemUI is up, then wait 20s so boot storm & sdhms settle
  i=0
  while [ $i -lt 30 ]; do
    [ -n "$(pidof com.android.systemui 2>/dev/null)" ] && break
    sleep 2
    i=$((i + 1))
  done
  sleep 20

  {
    echo "=== Galaxy A36 Ultimate Suite v2.1 (boot-completed) ==="
    echo "Timestamp: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Zygote64 PID: $(pidof zygote64 2>/dev/null)"
    sh "$MODDIR/apply_temp.sh"
  } > "$LOG" 2>&1

  # Re-enforce swappiness=80 after Samsung sdhms finishes late init
  sleep 45
  if [ -w /proc/sys/vm/swappiness ]; then
    CUR_SWP=$(cat /proc/sys/vm/swappiness 2>/dev/null)
    if [ "$CUR_SWP" != "80" ]; then
      echo 80 > /proc/sys/vm/swappiness 2>/dev/null || true
      echo "[+] Pos-sdhms: swappiness restaurado (${CUR_SWP} -> 80) em $(date '+%H:%M:%S')" >> "$LOG"
    fi
  fi
) &
