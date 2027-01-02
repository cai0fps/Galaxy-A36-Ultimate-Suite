#!/system/bin/sh
MODDIR=$(dirname "$(readlink -f "$0")")

mount_if_needed() {
  SRC="$1"
  DST="$2"
  CTX="$3"
  MIN_SZ="$4"
  MARKER="$5"

  if [ ! -s "$SRC" ]; then
    echo "[!] Fonte ausente ou vazia: $SRC"
    return 1
  fi

  chmod 644 "$SRC"
  chcon "$CTX" "$SRC" 2>/dev/null || true

  CUR_SZ=$(stat -c %s "$DST" 2>/dev/null || echo 0)
  CUR_CTX=$(ls -Z "$DST" 2>/dev/null | awk '{print $1}')
  NEED=0
  [ "$CUR_SZ" -lt "$MIN_SZ" ] && NEED=1
  [ -n "$CUR_CTX" ] && [ "$CUR_CTX" != "$CTX" ] && NEED=1
  if [ "$NEED" -eq 0 ] && [ -n "$MARKER" ]; then
    head -n 60 "$DST" 2>/dev/null | grep -q "$MARKER" || grep -q -m 1 "$MARKER" "$DST" 2>/dev/null || NEED=1
  fi

  if [ "$NEED" -eq 1 ]; then
    # Peel up to 3 stacked bind-mount layers cleanly before mounting fresh
    TRIES=0
    while [ $TRIES -lt 3 ]; do
      /system/bin/umount "$DST" 2>/dev/null || break
      TRIES=$((TRIES + 1))
    done
    /system/bin/mount -o bind "$SRC" "$DST" || { echo "[!] Falha ao montar $DST"; return 1; }
    echo "[+] Mount aplicado: $DST"
  else
    echo "[+] Valido: $DST"
  fi

  NEW_SZ=$(stat -c %s "$DST" 2>/dev/null || echo 0)
  if [ "$NEW_SZ" -lt "$MIN_SZ" ]; then
    echo "[!] ERRO: $DST ficou com ${NEW_SZ} bytes!"
    return 1
  fi
  echo "    -> ${NEW_SZ} bytes"
  return 0
}

put_if_diff() {
  NS="$1"
  KEY="$2"
  VAL="$3"
  CUR=$(cmd settings get "$NS" "$KEY" 2>/dev/null)
  if [ "$CUR" != "$VAL" ]; then
    cmd settings put "$NS" "$KEY" "$VAL" >/dev/null 2>&1
  fi
}

# 1. Clear stale Camera LOG prefs safely while preserving app UID:GID and MCS SELinux label
PREF_DIR="/data/user/0/com.sec.android.app.camera/shared_prefs"
PREF="$PREF_DIR/com.sec.android.app.camera_preferences.xml"
if [ -f "$PREF" ]; then
  if grep -q "log_pro_video_indicator" "$PREF" 2>/dev/null || grep -q "log_video_settings" "$PREF" 2>/dev/null || grep -q "pref_log_video" "$PREF" 2>/dev/null; then
    UG=$(stat -c "%u:%g" "$PREF_DIR" 2>/dev/null)
    sed -i '/log_pro_video_indicator/d; /log_video_settings/d; /pref_log_video/d' "$PREF"
    [ -n "$UG" ] && chown "$UG" "$PREF" 2>/dev/null
    chmod 660 "$PREF" 2>/dev/null
    echo "[+] Preferencias antigas de LOG da Camera limpas"
  fi
  restorecon -F "$PREF" >/dev/null 2>&1 || true
fi

# 2. Enforce vendor_configs_file SELinux label on vendor permission XMLs too
if [ -d "$MODDIR/system/vendor/etc/permissions" ]; then
  chcon -R u:object_r:vendor_configs_file:s0 "$MODDIR/system/vendor/etc" 2>/dev/null || true
  for f in "$MODDIR/system/vendor/etc/permissions/"*.xml; do
    [ -f "$f" ] || continue
    bn=$(basename "$f")
    dst="/vendor/etc/permissions/$bn"
    if [ -f "$dst" ]; then
      dctx=$(ls -Z "$dst" 2>/dev/null | awk '{print $1}')
      if [ "$dctx" != "u:object_r:vendor_configs_file:s0" ]; then
        /system/bin/umount "$dst" 2>/dev/null || true
        /system/bin/mount -o bind "$f" "$dst" 2>/dev/null || true
      fi
    fi
  done
fi

# 3. Repair / bind-mount all 4 primary files safely (respects paused AdBlock state)
ERR=0
mount_if_needed "$MODDIR/system/cameradata/camera-feature.xml" "/system/cameradata/camera-feature.xml" "u:object_r:system_file:s0" 10000 "SUPPORT_HISTOGRAM" || ERR=1
mount_if_needed "$MODDIR/system/etc/floating_feature.xml" "/system/etc/floating_feature.xml" "u:object_r:system_file:s0" 20000 "LOW_HEAT_MODE" || ERR=1
mount_if_needed "$MODDIR/system/vendor/etc/floating_feature.xml" "/vendor/etc/floating_feature.xml" "u:object_r:vendor_configs_file:s0" 15000 "LOW_HEAT_MODE" || ERR=1

if [ -f "$MODDIR/.adblock_paused" ]; then
  mount_if_needed "$MODDIR/hosts_clean" "/system/etc/hosts" "u:object_r:system_file:s0" 20 "localhost" || ERR=1
else
  mount_if_needed "$MODDIR/system/etc/hosts" "/system/etc/hosts" "u:object_r:system_file:s0" 100000 "0.0.0.0" || ERR=1
fi

# 4. Apply safe system settings only when needed (preserves user's animations & profile)
put_if_diff system adaptive_fast_charging 1
put_if_diff system super_fast_charging 1
put_if_diff global restricted_device_performance 0,0
put_if_diff global force_resizable_activities 1
put_if_diff global enable_freeform_support 1
put_if_diff secure sem_wifi_developer_option_visible 1
put_if_diff global sem_wifi_developer_option_visible 1

CUR_ANIM=$(cmd settings get global window_animation_scale 2>/dev/null)
if [ -z "$CUR_ANIM" ] || [ "$CUR_ANIM" = "null" ]; then
  cmd settings put global window_animation_scale 0.75 >/dev/null 2>&1
  cmd settings put global transition_animation_scale 0.75 >/dev/null 2>&1
  cmd settings put global animator_duration_scale 0.75 >/dev/null 2>&1
fi

# 5. Balanced VM / Network tuning (TCP BBR + ZRAM LZ4 when safe)
if [ -w /proc/sys/vm/swappiness ]; then
  echo 80 > /proc/sys/vm/swappiness 2>/dev/null || true
fi
if [ -w /proc/sys/vm/vfs_cache_pressure ]; then
  echo 80 > /proc/sys/vm/vfs_cache_pressure 2>/dev/null || true
fi
if [ -w /proc/sys/net/ipv4/tcp_congestion_control ] && grep -qw bbr /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null; then
  echo bbr > /proc/sys/net/ipv4/tcp_congestion_control 2>/dev/null || true
fi

# Switch ZRAM to lz4 ONLY when safe (prevents OOM while heavy swap is active)
Z_ALGO_FILE="/sys/block/zram0/comp_algorithm"
if [ -r "$Z_ALGO_FILE" ] && ! grep -q '\[lz4\]' "$Z_ALGO_FILE" 2>/dev/null && grep -qw lz4 "$Z_ALGO_FILE" 2>/dev/null; then
  Z_USED_KB=$(awk '/zram0/ {print $4+0}' /proc/swaps 2>/dev/null)
  M_AVAIL_KB=$(awk '/^MemAvailable:/ {print $2+0}' /proc/meminfo 2>/dev/null)
  Z_SIZE=$(cat /sys/block/zram0/disksize 2>/dev/null)
  if [ "${Z_USED_KB:-9999999}" -lt 524288 ] && [ "${M_AVAIL_KB:-0}" -gt $(( ${Z_USED_KB:-0} * 2 + 524288 )) ]; then
    swapoff /dev/block/zram0 2>/dev/null && \
    echo 1 > /sys/block/zram0/reset 2>/dev/null && \
    echo lz4 > "$Z_ALGO_FILE" 2>/dev/null && \
    echo "${Z_SIZE:-4294967296}" > /sys/block/zram0/disksize 2>/dev/null && \
    mkswap /dev/block/zram0 >/dev/null 2>&1 && \
    swapon /dev/block/zram0 >/dev/null 2>&1 && \
    echo "[+] ZRAM alterado com seguranca para lz4" || echo "[!] ZRAM mantido no algoritmo atual"
  else
    echo "[i] ZRAM em uso alto (${Z_USED_KB} kB) — troca para lz4 adiada para seguranca"
  fi
fi

# 6. UFS I/O read-ahead tuning (512 -> 128 KB reduces random read latency & buffer RAM)
IO_CNT=0
for f in /sys/block/sd*/queue/read_ahead_kb /sys/block/dm-*/queue/read_ahead_kb; do
  if [ -w "$f" ]; then
    echo 128 > "$f" 2>/dev/null && IO_CNT=$((IO_CNT + 1))
  fi
done

echo "[+] Settings, TCP BBR, VM (swappiness/vfs=80), I/O (${IO_CNT} devs -> 128KB) e SELinux verificados"

if [ "$ERR" -ne 0 ]; then
  echo "[!] Um ou mais mounts falharam — verifique acima."
  exit 1
fi
echo "[+] Galaxy A36 Ultimate Suite v2.2: TUDO OK!"
