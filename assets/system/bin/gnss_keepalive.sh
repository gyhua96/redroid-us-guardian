#!/system/bin/sh
sleep 6
export CLASSPATH=/system/framework/gnss_keepalive.dex
exec /system/bin/app_process64 /system/bin GnssKeepAlive
