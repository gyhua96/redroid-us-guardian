#!/system/bin/sh
# Autonomous US Google Services Wakeup Worker
# Generates low-frequency, genuine US daytime traffic over tun0 VPN

LOG="/data/adb/us_wakeup.log"
STATE="/data/adb/us_wakeup.state"
CONF="/data/adb/us_gps.conf"
FORCE=0
[ "$1" = "--force" ] && FORCE=1

log_msg() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S %Z')] $1" >> "$LOG"
  if [ -f "$LOG" ] && [ "$(wc -l < "$LOG")" -gt 300 ]; then
    tail -n 200 "$LOG" > "${LOG}.tmp" && mv "${LOG}.tmp" "$LOG"
  fi
}

# 1. Check US Daytime Window (09:00 - 21:59 local TZ) unless --force
HOUR=$(date +%H | sed 's/^0//')
[ -z "$HOUR" ] && HOUR=0
if [ "$FORCE" -ne 1 ]; then
  if [ "$HOUR" -lt 9 ] || [ "$HOUR" -ge 22 ]; then
    exit 0
  fi
fi

# 2. Check VPN tun0 & Exit IP before touching any Google service
if ! ip link show tun0 >/dev/null 2>&1; then
  log_msg "SKIP: tun0 is DOWN (VPN not active)"
  exit 1
fi

TRACE=$(/data/adb/magisk/busybox wget -qO- -T 10 http://cloudflare.com/cdn-cgi/trace 2>/dev/null)
EXIT_IP=$(echo "$TRACE" | grep '^ip=' | cut -d= -f2)
EXIT_LOC=$(echo "$TRACE" | grep '^loc=' | cut -d= -f2)
if [ "$EXIT_LOC" != "US" ] || [ -z "$EXIT_IP" ]; then
  log_msg "SKIP: Exit IP not US (ip=${EXIT_IP:-none}, loc=${EXIT_LOC:-none})"
  exit 1
fi

# 3. Load current US coordinates (override via /data/adb/us_gps.conf if desired)
LAT="34.0219"
LNG="-118.3965"
[ -f "$CONF" ] && . "$CONF"

# 4. Determine rotation index (0, 1, 2)
TODAY=$(date +%Y-%m-%d)
COUNT=0
LAST_TS=0
if [ -f "$STATE" ]; then
  . "$STATE"
fi
[ "$STATE_DATE" != "$TODAY" ] && COUNT=0
NOW_TS=$(date +%s)

if [ "$FORCE" -ne 1 ]; then
  # Max 3 runs per US day, minimum 3 hours (10800s) apart
  if [ "$COUNT" -ge 3 ]; then
    exit 0
  fi
  DIFF=$((NOW_TS - LAST_TS))
  if [ "$DIFF" -lt 10800 ]; then
    exit 0
  fi
fi

ROT=$((COUNT % 3))
log_msg "START: ip=$EXIT_IP loc=$EXIT_LOC coord=$LAT,$LNG run=$((COUNT+1))/3 rot=$ROT force=$FORCE"

# 5. Wake Google Play Store (GMS / Vending sync traffic)
am start -n com.android.vending/com.android.vending.AssetBrowserActivity >/dev/null 2>&1 || \
  monkey -p com.android.vending -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 10

# 6. Wake Google Maps at current US residential coordinates
am start -a android.intent.action.VIEW -d "geo:${LAT},${LNG}?q=${LAT},${LNG}" com.google.android.apps.maps >/dev/null 2>&1
sleep 12

# 7. Rotate third Google app (YouTube / Google App / Chrome)
case "$ROT" in
  0)
    am start -a android.intent.action.VIEW -d "https://www.youtube.com/" com.google.android.youtube >/dev/null 2>&1
    APP_TAG="youtube"
    ;;
  1)
    monkey -p com.google.android.googlequicksearchbox -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
    APP_TAG="google_app"
    ;;
  *)
    am start -n com.android.chrome/com.google.android.apps.chrome.Main -d "https://www.google.com/search?q=weather" >/dev/null 2>&1 || \
      am start -a android.intent.action.VIEW -d "https://www.google.com/search?q=weather" >/dev/null 2>&1
    APP_TAG="chrome"
    ;;
esac
sleep 12

# 8. Return to Home screen
input keyevent KEYCODE_HOME >/dev/null 2>&1

# 9. Save state
NEW_COUNT=$((COUNT + 1))
cat <<EOF > "$STATE"
STATE_DATE="$TODAY"
COUNT=$NEW_COUNT
LAST_TS=$NOW_TS
EOF

log_msg "DONE: ip=$EXIT_IP apps=vending,maps,$APP_TAG count=$NEW_COUNT/3"
