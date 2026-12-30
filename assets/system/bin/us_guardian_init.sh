#!/system/bin/sh
export PATH=/product/bin:/apex/com.android.runtime/bin:/apex/com.android.art/bin:/system_ext/bin:/system/bin:/system/xbin:/vendor/bin:/sbin

SRC=/system/etc/us_guardian
PKG=$SRC/pkg
TZ_DEFAULT="America/Los_Angeles"
[ -f /system/etc/us_guardian/default.tz ] && TZ_DEFAULT=$(cat /system/etc/us_guardian/default.tz)

# 1. Idempotent leak isolation, timezone & location permissions
settings put global wifi_scan_always_enabled 0
settings put global ble_scan_always_enabled 0
settings put global auto_time_zone 0
settings put global verifier_verify_adb_installs 0
settings put global package_verifier_enable 0
settings put secure location_mode 3
settings put secure always_on_vpn_app com.v2ray.ang.fdroid
settings put secure always_on_vpn_lockdown 0
settings put secure allowed_geolocation_origins "https://www.google.com http://www.google.com https://www.google.co.uk http://www.google.co.uk" 2>/dev/null || true
svc bluetooth disable 2>/dev/null || true

setprop persist.sys.timezone "$TZ_DEFAULT"
service call alarm 3 s16 "$TZ_DEFAULT" >/dev/null 2>&1 || true

for pkg_perm in \
  "com.google.android.gms:android.permission.ACCESS_FINE_LOCATION" \
  "com.google.android.gms:android.permission.ACCESS_COARSE_LOCATION" \
  "com.google.android.gms:android.permission.ACCESS_BACKGROUND_LOCATION" \
  "com.google.android.googlequicksearchbox:android.permission.ACCESS_FINE_LOCATION" \
  "com.google.android.googlequicksearchbox:android.permission.ACCESS_COARSE_LOCATION" \
  "com.google.android.googlequicksearchbox:android.permission.ACCESS_BACKGROUND_LOCATION" \
  "org.cromite.cromite:android.permission.ACCESS_FINE_LOCATION" \
  "org.cromite.cromite:android.permission.ACCESS_COARSE_LOCATION"
do
  pm grant "${pkg_perm%%:*}" "${pkg_perm#*:}" 2>/dev/null || true
done

# 2. First-boot bootstrap (when running with a fresh /data volume)
if [ ! -f /data/adb/.us_guardian_initialized ]; then
  mkdir -p /data/adb/service.d /data/adb/modules
  cp -f "$SRC/gnss-hal.pristine" /data/adb/gnss-hal.pristine
  cp -f "$SRC/rz_monitor.sh" /data/adb/rz_monitor.sh
  cp -f "$SRC/us_google_wakeup.sh" /data/adb/us_google_wakeup.sh
  cp -f "$SRC/us_google_wakeup_daemon.sh" /data/adb/service.d/us_google_wakeup_daemon.sh
  chmod 755 /data/adb/rz_monitor.sh /data/adb/us_google_wakeup.sh /data/adb/service.d/us_google_wakeup_daemon.sh

  # Disable built-in Magisk Zygisk (replaced by ReZygisk for SELinux-disabled ReDroid)
  if command -v magisk >/dev/null 2>&1; then
    magisk --sqlite "REPLACE INTO settings (key,value) VALUES('zygisk',0);" 2>/dev/null || true
    for z in "$PKG"/ReZygisk*.zip "$PKG"/Vector*.zip "$PKG"/PlayIntegrityFix*.zip; do
      [ -f "$z" ] && magisk --install-module "$z" >/dev/null 2>&1 || true
    done
    # Enable Keystore provider spoofing in PlayIntegrityFix
    if [ -f /data/adb/modules/playintegrityfix/pif.prop ]; then
      sed -i 's/^spoofProvider=.*/spoofProvider=true/' /data/adb/modules/playintegrityfix/pif.prop
      cp -f /data/adb/modules/playintegrityfix/pif.prop /data/adb/pif.prop
    fi
  fi

  # Install bundled APKs if present
  for apk in "$PKG"/*.apk; do
    [ -f "$apk" ] && pm install -r -g "$apk" >/dev/null 2>&1 || true
  done

  touch /data/adb/.us_guardian_initialized
fi
