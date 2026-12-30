#!/system/bin/sh
# Daemon for autonomous US Google services daytime wakeup
sleep 60
while true; do
  # Random jitter 0..900s (0..15 min) so triggers are never fixed-clock
  RAND=$(od -An -N2 -tu2 /dev/urandom 2>/dev/null | tr -d ' ')
  [ -z "$RAND" ] && RAND=300
  JITTER=$((RAND % 900))
  sleep "$JITTER"
  sh /data/adb/us_google_wakeup.sh >/dev/null 2>&1
  # Check again in ~30 minutes
  sleep 1800
done &
