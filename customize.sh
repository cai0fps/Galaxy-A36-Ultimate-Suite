#!/system/bin/sh
ui_print "--------------------------------------------"
ui_print "    Galaxy A36 Ultimate Suite (v2.1)        "
ui_print "    Target: SM-A366E / a36xq (SM6475)       "
ui_print "--------------------------------------------"
ui_print "- Camera Mod (One UI 9 + 0.5x em UHD 30)"
ui_print "- One UI 9 Tweaks (System & Vendor)"
ui_print "- post-fs-data sync + boot-completed async"
ui_print "- TCP BBR + VM/ZRAM + I/O 128KB tuning"
ui_print "- AdBlock Hosts (pausavel e atualizavel)"
ui_print "- Dynamic Live WebUI v2.1 + BT Diagnostics"
ui_print "- Configurando permissoes e SELinux..."
set_perm_recursive "$MODPATH/system" 0 0 0755 0644
set_perm_recursive "$MODPATH/webroot" 0 0 0755 0644
set_perm "$MODPATH/hosts_clean" 0 0 0644
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/boot-completed.sh" 0 0 0755
set_perm "$MODPATH/apply_temp.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/webui_api.sh" 0 0 0755
chcon -R u:object_r:system_file:s0 "$MODPATH/system" 2>/dev/null || true
chcon -R u:object_r:vendor_configs_file:s0 "$MODPATH/system/vendor/etc" 2>/dev/null || true
chcon u:object_r:system_file:s0 "$MODPATH/hosts_clean" 2>/dev/null || true
ui_print "- Instalacao concluida!"
