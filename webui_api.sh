#!/system/bin/sh
MODDIR=$(dirname "$(readlink -f "$0")")
ACTION="${1:-fast}"

emit_kv() {
  V=""
  if [ -r "$2" ]; then
    read -r V < "$2" 2>/dev/null
  fi
  echo "$1=${V:-$3}"
}

emit_fast() {
  BAT="/sys/class/power_supply/battery"
  emit_kv LVL "$BAT/capacity" 0
  emit_kv TMP "$BAT/temp" 0
  emit_kv CUR "$BAT/current_now" 0
  emit_kv AVG "$BAT/current_avg" 0
  emit_kv VLT "$BAT/voltage_now" 0
  emit_kv HLT "$BAT/fg_asoc" 0
  emit_kv CYC "$BAT/battery_cycle" 0
  emit_kv STS "$BAT/status" Unknown
  emit_kv DCS "$BAT/direct_charging_status" 0
  emit_kv HVC "$BAT/hv_charger_status" 0
  emit_kv SRC "$BAT/batt_charging_source" 0
  emit_kv FCAP "$BAT/batt_full_capacity" 100
  emit_kv CPU0 /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq 0
  emit_kv CPU4 /sys/devices/system/cpu/cpufreq/policy4/scaling_cur_freq 0
  echo "TCP=$(cat /proc/sys/net/ipv4/tcp_congestion_control 2>/dev/null || echo cubic)"
  echo "SWAPN=$(cat /proc/sys/vm/swappiness 2>/dev/null || echo 0)"
  emit_kv RA /sys/block/sda/queue/read_ahead_kb 512
  if [ -r /sys/block/zram0/comp_algorithm ]; then
    read -r ZA < /sys/block/zram0/comp_algorithm 2>/dev/null
    ZALGO=$(echo "$ZA" | sed -n 's/.*\[\([^]]*\)\].*/\1/p')
    echo "ZALGO=${ZALGO:-lzo-rle}"
  else
    echo "ZALGO=--"
  fi

  awk '
    /^MemTotal:/ { mt=$2 }
    /^MemAvailable:/ { ma=$2 }
    /zram0/ { zt=$3; zu=$4 }
    END { printf "MEM_TOT=%d\nMEM_AVL=%d\nZRAM_TOT=%d\nZRAM_USD=%d\n", mt+0, ma+0, zt+0, zu+0 }
  ' /proc/meminfo /proc/swaps 2>/dev/null

  stat -c "%s" \
    /system/cameradata/camera-feature.xml \
    /system/etc/floating_feature.xml \
    /vendor/etc/floating_feature.xml \
    /system/etc/hosts 2>/dev/null | awk '
    NR==1 { c=$1 }
    NR==2 { s=$1 }
    NR==3 { v=$1 }
    NR==4 { h=$1 }
    END { printf "CAM_SZ=%d\nSYS_SZ=%d\nVND_SZ=%d\nHST_SZ=%d\n", c+0, s+0, v+0, h+0 }
  '

  if [ -f "$MODDIR/.adblock_paused" ]; then
    echo "ADB_PAUSED=1"
  else
    echo "ADB_PAUSED=0"
  fi
}

emit_full() {
  emit_fast

  SRC_HST="$MODDIR/system/etc/hosts"
  SRC_SZ=$(stat -c %s "$SRC_HST" 2>/dev/null || echo 0)
  CACHE="/data/local/tmp/.a36_hosts_cnt"
  CNT=0
  if [ -r "$CACHE" ]; then
    read -r C_SZ C_CNT < "$CACHE" 2>/dev/null
    [ "$C_SZ" = "$SRC_SZ" ] && CNT="$C_CNT"
  fi
  if [ "$CNT" = "0" ] && [ "$SRC_SZ" -gt 1000 ]; then
    CNT=$(grep -c '^0\.0\.0\.0 ' "$SRC_HST" 2>/dev/null || echo 0)
    echo "$SRC_SZ $CNT" > "$CACHE" 2>/dev/null
  fi
  echo "HST_CNT=$CNT"

  cmd settings list global 2>/dev/null | awk -F= '
    $1=="sem_low_heat_mode" { lh=$2 }
    $1=="window_animation_scale" { an=$2 }
    $1=="protect_battery" { pb=$2 }
    $1=="battery_protection_threshold" { pt=$2 }
    END {
      printf "LH=%s\nANIM=%s\nPBAT=%s\nPBTH=%s\n", (lh==""?"0":lh), (an==""?"0.75":an), (pb==""?"0":pb), (pt==""?"80":pt)
    }
  '
  cmd settings list secure 2>/dev/null | awk -F= '
    $1=="refresh_rate_mode" { rr=$2 }
    $1=="reduce_bright_colors_activated" { ed=$2 }
    END {
      printf "HZ=%s\nEDIM=%s\n", (rr==""?"1":rr), (ed==""?"0":ed)
    }
  '
  cmd settings list system 2>/dev/null | awk -F= '
    $1=="k2hd_effect" { k2=$2 }
    $1=="tube_amp_effect" { tb=$2 }
    END {
      printf "K2HD=%s\nTUBE=%s\n", (k2==""?"0":k2), (tb==""?"0":tb)
    }
  '

  echo "ADB_PORT=$(getprop service.adb.tcp.port)"
  WIFI_IP=$(ip -4 -o addr show wlan0 2>/dev/null | awk '{split($4,a,"/"); print a[1]; exit}')
  echo "WIFI_IP=${WIFI_IP:-Sem Wi-Fi}"

  ZPID=$(pidof zygote64 2>/dev/null | awk '{print $1}')
  Z_CAM=0; Z_FF=0
  if [ -n "$ZPID" ] && [ -r "/proc/$ZPID/mountinfo" ]; then
    grep -q "/system/cameradata/camera-feature.xml" "/proc/$ZPID/mountinfo" 2>/dev/null && Z_CAM=1
    if grep -q "/system/etc/floating_feature.xml" "/proc/$ZPID/mountinfo" 2>/dev/null; then
      # Confirm mounted floating_feature actually contains our LOW_HEAT_MODE flag
      FF_SRC=$(awk '$5=="/system/etc/floating_feature.xml" {print $4}' "/proc/$ZPID/mountinfo" | tail -n 1)
      if [ -n "$FF_SRC" ] && grep -q "LOW_HEAT_MODE" "/data${FF_SRC}" 2>/dev/null; then
        Z_FF=1
      fi
    fi
  fi
  echo "ZYG_CAM=$Z_CAM"
  echo "ZYG_FF=$Z_FF"
  UMNT=$(/data/adb/ksu/bin/ksud feature get kernel_umount 2>/dev/null | awk '/^Value:/ {v=$2} END {print (v==""?0:v)}')
  echo "KSU_UMOUNT=${UMNT:-0}"
}

emit_bt() {
  ROUTE=$(dumpsys audio 2>/dev/null | awk '
    /^- STREAM_MUSIC:/ { in_m=1; next }
    in_m && /^   Devices:/ { sub(/^   Devices:[ \t]*/, ""); print; exit }
    in_m && /^- STREAM_/ { exit }
  ')
  echo "BT_ROUTE=${ROUTE:-speaker}"

  dumpsys bluetooth_manager 2>/dev/null | awk '
    BEGIN {
      act="null"; offload="true"; dual="false"; playing="false"
      codec=""; sr=""; bps=""; ch=""; sp1="0"; caps=""; ble_list=""; br_conn=""; batt=""
    }
    /\[ACL BR\/EDR:Y/ {
      line=$0
      sub(/^.*\] /, "", line)
      if (line != "") br_conn = (br_conn=="" ? line : br_conn ", " line)
    }
    /\[ACL BR\/EDR:N LE:Y\]/ {
      line=$0
      sub(/^.*\] /, "", line)
      if (line != "") ble_list = (ble_list=="" ? line : ble_list ", " line)
    }
    /^  Devices in DB:/ { in_db=1; next }
    in_db && /^    ..:..:/ {
      n=split($0, p, " \\| ")
      if (n >= 2) {
        mac=p[1]; gsub(/^[ \t]+|[ \t]+$/, "", mac)
        nm=p[2]; gsub(/^[ \t]+|[ \t]+$/, "", nm)
        db[mac]=nm
      }
      next
    }
    in_db && !/^    / { in_db=0 }

    /^Profile: A2dpService/ { in_a2dp=1; in_caps=0; next }
    /^Profile: / && !/^Profile: A2dpService/ { in_a2dp=0; in_sm=0; in_caps=0 }

    in_a2dp && /^  mActiveDevice:/ {
      act=$2; gsub(/^[ \t]+|[ \t]+$/, "", act)
    }
    in_a2dp && /^  mA2dpOffloadEnabled:/ { offload=$2 }
    in_a2dp && /^  mDualPlayMode:/ { dual=$2 }

    /A2dpStateMachine/ && (/for / || /\(/) {
      in_sm=1; in_caps=0
      sm_mac=""
      if (match($0, /[0-9A-Za-z]{2}(:[0-9A-Za-z]{2}){5}/)) {
        sm_mac=substr($0, RSTART, RLENGTH)
      }
      is_target = (act != "null" && sm_mac == act) ? 1 : 0
      next
    }
    in_sm && /^[ \t]*StateMachine(Log)?:/ {
      in_sm=0; in_caps=0; next
    }
    in_sm && is_target && /^[ \t]*mIsPlaying:/ { playing=$2 }
    in_sm && is_target && /^[ \t]*mCodecConfig:[ \t]*\{/ {
      line=$0
      if (match(line, /codecName:[^,}]+/)) { codec=substr(line, RSTART+10, RLENGTH-10) }
      if (match(line, /mSampleRate:[^,}]+/)) { sr=substr(line, RSTART+12, RLENGTH-12) }
      if (match(line, /mBitsPerSample:[^,}]+/)) { bps=substr(line, RSTART+15, RLENGTH-15) }
      if (match(line, /mChannelMode:[^,}]+/)) { ch=substr(line, RSTART+13, RLENGTH-13) }
      if (match(line, /mCodecSpecific1:[^,}]+/)) { sp1=substr(line, RSTART+16, RLENGTH-16) }
    }
    in_sm && is_target && /^[ \t]*mCodecsSelectableCapabilities:[ \t]*$/ {
      in_caps=1; next
    }
    in_sm && is_target && in_caps {
      if ($0 ~ /^[ \t]+\{.*codecName:/) {
        line=$0
        while (match(line, /codecName:[^,}]+/)) {
          c=substr(line, RSTART+10, RLENGTH-10)
          if (!(c in seen_c)) {
            seen_c[c]=1
            caps = (caps=="" ? c : caps ", " c)
          }
          line=substr(line, RSTART+RLENGTH)
        }
      } else {
        in_caps=0
      }
    }
    (in_sm && is_target && /mBatteryLevel:[ \t]*[0-9]+/) || (act != "null" && index($0, act) > 0 && /BatteryLevel/) {
      if (match($0, /BatteryLevel:[ \t]*[0-9]+/)) {
        sub_s=substr($0, RSTART, RLENGTH)
        if (match(sub_s, /[0-9]+/)) {
          v=substr(sub_s, RSTART, RLENGTH)
          if (v+0 >= 0 && v+0 <= 100) batt=v
        }
      }
    }
    END {
      dev_name = (act != "null" && (act in db)) ? db[act] : (br_conn != "" ? br_conn : "Nenhum")
      printf "BT_ACTIVE_MAC=%s\n", act
      printf "BT_DEV_NAME=%s\n", dev_name
      printf "BT_BLE_CONN=%s\n", (ble_list=="" ? "Nenhum" : ble_list)
      printf "BT_CODEC=%s\n", (codec=="" ? "--" : codec)
      printf "BT_SR=%s\n", (sr=="" ? "--" : sr)
      printf "BT_BPS=%s\n", (bps=="" ? "--" : bps)
      printf "BT_CH=%s\n", (ch=="" ? "--" : ch)
      printf "BT_SP1=%s\n", sp1
      printf "BT_CAPS=%s\n", (caps=="" ? "--" : caps)
      printf "BT_OFFLOAD=%s\n", offload
      printf "BT_DUAL=%s\n", dual
      printf "BT_PLAYING=%s\n", playing
      printf "BT_BATT=%s\n", (batt=="" ? "--" : batt)
    }
  '
}

toggle_adblock() {
  MODE="$1"
  if [ "$MODE" = "off" ]; then
    touch "$MODDIR/.adblock_paused"
    chmod 644 "$MODDIR/hosts_clean"
    chcon u:object_r:system_file:s0 "$MODDIR/hosts_clean" 2>/dev/null || true
    /system/bin/umount /system/etc/hosts 2>/dev/null || true
    /system/bin/mount -o bind "$MODDIR/hosts_clean" /system/etc/hosts
    echo "AdBlock pausado (hosts limpo montado com seguranca)."
  else
    rm -f "$MODDIR/.adblock_paused"
    chmod 644 "$MODDIR/system/etc/hosts"
    chcon u:object_r:system_file:s0 "$MODDIR/system/etc/hosts" 2>/dev/null || true
    /system/bin/umount /system/etc/hosts 2>/dev/null || true
    /system/bin/mount -o bind "$MODDIR/system/etc/hosts" /system/etc/hosts
    echo "AdBlock ativado ($(stat -c %s /system/etc/hosts 2>/dev/null) bytes)."
  fi
}

toggle_adbwifi() {
  MODE="$1"
  if [ "$MODE" = "on" ]; then
    setprop service.adb.tcp.port 5555
    stop adbd
    start adbd
    echo "ADB Wi-Fi ativado na porta 5555"
  else
    setprop service.adb.tcp.port -1
    stop adbd
    start adbd
    echo "ADB Wi-Fi desativado"
  fi
}

fix_cam_log() {
  am force-stop com.sec.android.app.camera >/dev/null 2>&1
  am force-stop com.samsung.android.app.cameraassistant >/dev/null 2>&1
  PREF_DIR="/data/user/0/com.sec.android.app.camera/shared_prefs"
  PREF="$PREF_DIR/com.sec.android.app.camera_preferences.xml"
  if [ -f "$PREF" ]; then
    UG=$(stat -c "%u:%g" "$PREF_DIR" 2>/dev/null)
    sed -i '/log_pro_video_indicator/d; /log_video_settings/d; /pref_log_video/d' "$PREF"
    [ -n "$UG" ] && chown "$UG" "$PREF" 2>/dev/null
    chmod 660 "$PREF" 2>/dev/null
    restorecon -F "$PREF" >/dev/null 2>&1 || true
  fi
  echo "Preferencias LOG limpas (SELinux MCS preservado) e Camera reiniciada."
}

update_hosts() {
  URL="https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts"
  TMP="$MODDIR/.hosts_download.tmp"
  DST="$MODDIR/system/etc/hosts"
  rm -f "$TMP"
  if [ ! -x /system/bin/curl ]; then
    echo "ERR:curl indisponivel no sistema."
    return 1
  fi
  if ! /system/bin/curl -fsSL --connect-timeout 10 --max-time 45 "$URL" -o "$TMP" 2>/dev/null; then
    rm -f "$TMP"
    echo "ERR:Falha ao baixar lista (verifique a internet)."
    return 1
  fi
  SZ=$(stat -c %s "$TMP" 2>/dev/null || echo 0)
  if [ "$SZ" -lt 500000 ] || ! grep -q -m 1 '^0\.0\.0\.0 ' "$TMP" 2>/dev/null; then
    rm -f "$TMP"
    echo "ERR:Arquivo invalido (${SZ} B). Hosts atual preservado."
    return 1
  fi
  tr -d '\r' < "$TMP" > "${TMP}.clean" && mv -f "${TMP}.clean" "$DST"
  rm -f "$TMP"
  chmod 644 "$DST"
  chcon u:object_r:system_file:s0 "$DST" 2>/dev/null || true
  NEW_SZ=$(stat -c %s "$DST" 2>/dev/null || echo 0)
  CNT=$(grep -c '^0\.0\.0\.0 ' "$DST" 2>/dev/null || echo 0)
  echo "$NEW_SZ $CNT" > /data/local/tmp/.a36_hosts_cnt 2>/dev/null
  if [ ! -f "$MODDIR/.adblock_paused" ]; then
    /system/bin/umount /system/etc/hosts 2>/dev/null || true
    /system/bin/mount -o bind "$DST" /system/etc/hosts
    echo "OK:Hosts atualizado! ${CNT} dominios (${NEW_SZ} B) ativos."
  else
    echo "OK:Lista atualizada (${CNT} dominios). AdBlock segue pausado."
  fi
}

show_boot_log() {
  LOG="/data/local/tmp/z_a36_suite.log"
  if [ -r "$LOG" ]; then
    cat "$LOG"
  else
    echo "Nenhum log de boot registrado ainda (aguarde o proximo boot/soft-reboot ou toque em Reparar)."
  fi
}

check_update() {
  URL=$(awk -F= '/^updateJson=/ {sub(/^updateJson=/,""); print; exit}' "$MODDIR/module.prop" 2>/dev/null)
  LOCAL_VC=$(awk -F= '/^versionCode=/ {print $2+0; exit}' "$MODDIR/module.prop" 2>/dev/null)
  LOCAL_V=$(awk -F= '/^version=/ {print $2; exit}' "$MODDIR/module.prop" 2>/dev/null)
  if [ -z "$URL" ] || [ ! -x /system/bin/curl ]; then
    echo "ERR:updateJson ou curl indisponivel."
    return 1
  fi
  JSON=$(/system/bin/curl -fsSL --connect-timeout 8 --max-time 15 "$URL" 2>/dev/null)
  if [ -z "$JSON" ]; then
    echo "ERR:Falha ao consultar GitHub (verifique a internet)."
    return 1
  fi
  REM_VC=$(echo "$JSON" | sed -n 's/.*"versionCode"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' | head -n 1)
  REM_V=$(echo "$JSON" | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
  if [ -z "$REM_VC" ]; then
    echo "ERR:Resposta invalida de update.json."
    return 1
  fi
  if [ "$REM_VC" -gt "${LOCAL_VC:-0}" ]; then
    echo "UPDATE:Nova versao disponivel: ${REM_V} (instalada: v${LOCAL_V}). Atualize pelo KernelSU Manager!"
  else
    echo "OK:Modulo atualizado (v${LOCAL_V} / code ${LOCAL_VC})."
  fi
}

case "$ACTION" in
  fast) emit_fast ;;
  full) emit_full ;;
  bt) emit_bt ;;
  boot_log) show_boot_log ;;
  check_update) check_update ;;
  adblock_on) toggle_adblock on ;;
  adblock_off) toggle_adblock off ;;
  update_hosts) update_hosts ;;
  adbwifi_on) toggle_adbwifi on ;;
  adbwifi_off) toggle_adbwifi off ;;
  fix_cam_log) fix_cam_log ;;
  *) emit_fast ;;
esac
