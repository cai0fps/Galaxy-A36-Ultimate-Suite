#!/system/bin/sh
MODDIR="${0%/*}"

# Runs BEFORE magic_mount_rs (metamount.sh).
# Because magic_mount_rs uses first-module-wins alphabetical ordering,
# a36_to_flagship beats z_a36_suite on /system/etc/floating_feature.xml.
# Our floating_feature.xml is a verified superset containing 100% of
# a36_to_flagship's flags plus all Galaxy A36 Ultimate Suite tweaks.
SRC_FF="$MODDIR/system/etc/floating_feature.xml"
FLAGSHIP_FF="/data/adb/modules/a36_to_flagship/system/etc/floating_feature.xml"
FLAGSHIP_BAK="$MODDIR/.flagship_ff.bak"

if [ -s "$SRC_FF" ] && [ -f "$FLAGSHIP_FF" ]; then
  if [ ! -f "$FLAGSHIP_BAK" ]; then
    cp -af "$FLAGSHIP_FF" "$FLAGSHIP_BAK" 2>/dev/null || true
  fi
  if ! cmp -s "$SRC_FF" "$FLAGSHIP_FF" 2>/dev/null; then
    cp -f "$SRC_FF" "$FLAGSHIP_FF" 2>/dev/null || true
    chmod 0644 "$FLAGSHIP_FF" 2>/dev/null || true
    chcon u:object_r:system_file:s0 "$FLAGSHIP_FF" 2>/dev/null || true
  fi
fi

# Ensure strict SELinux labels before magic_mount_rs mounts files
chcon -R u:object_r:system_file:s0 "$MODDIR/system" 2>/dev/null || true
chcon -R u:object_r:vendor_configs_file:s0 "$MODDIR/system/vendor/etc" 2>/dev/null || true
chcon u:object_r:system_file:s0 "$MODDIR/hosts_clean" 2>/dev/null || true
