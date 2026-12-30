#!/system/bin/sh
MODDIR=/data/adb/modules/rezygisk
cd "$MODDIR" || exit 1
rm -rf /data/adb/rezygisk
mkdir -p /data/adb/rezygisk
chmod 555 /data/adb/rezygisk
exec "$MODDIR/bin/zygisk-ptrace64" monitor
