#!/system/bin/sh
# Spoof device identity & release-keys build props to Google Pixel 8 Pro (husky, Android 14 native)
# Runs in on post-fs-data before zygote/GMS/WebView starts
RP=/sbin/magisk
[ -x "$RP" ] || RP=/system/bin/magisk

set_p() {
  "$RP" resetprop -n "$1" "$2" 2>/dev/null || "$RP" resetprop "$1" "$2" 2>/dev/null || true
}

MODEL="Pixel 8 Pro"
DEVICE="husky"
FP="google/husky/husky:14/UQ1A.240205.004/11269751:user/release-keys"

for p in \
  "ro.product.manufacturer:Google" \
  "ro.product.brand:google" \
  "ro.product.device:$DEVICE" \
  "ro.product.model:$MODEL" \
  "ro.product.name:$DEVICE" \
  "ro.product.board:$DEVICE" \
  "ro.product.product.manufacturer:Google" \
  "ro.product.product.brand:google" \
  "ro.product.product.device:$DEVICE" \
  "ro.product.product.model:$MODEL" \
  "ro.product.product.name:$DEVICE" \
  "ro.product.system.manufacturer:Google" \
  "ro.product.system.brand:google" \
  "ro.product.system.device:$DEVICE" \
  "ro.product.system.model:$MODEL" \
  "ro.product.system.name:$DEVICE" \
  "ro.product.bootimage.brand:google" \
  "ro.product.bootimage.device:$DEVICE" \
  "ro.product.bootimage.model:$MODEL" \
  "ro.product.bootimage.name:$DEVICE" \
  "ro.product.vendor.manufacturer:Google" \
  "ro.product.vendor.brand:google" \
  "ro.product.vendor.device:$DEVICE" \
  "ro.product.vendor.model:$MODEL" \
  "ro.product.vendor.name:$DEVICE" \
  "ro.product.odm.manufacturer:Google" \
  "ro.product.odm.brand:google" \
  "ro.product.odm.device:$DEVICE" \
  "ro.product.odm.model:$MODEL" \
  "ro.product.odm.name:$DEVICE" \
  "ro.product.system_ext.manufacturer:Google" \
  "ro.product.system_ext.brand:google" \
  "ro.product.system_ext.device:$DEVICE" \
  "ro.product.system_ext.model:$MODEL" \
  "ro.product.system_ext.name:$DEVICE" \
  "ro.soc.manufacturer:Google" \
  "ro.soc.model:Tensor G3" \
  "ro.build.characteristics:nosdcard" \
  "ro.build.type:user" \
  "ro.build.tags:release-keys" \
  "ro.build.flavor:${DEVICE}-user" \
  "ro.build.display.id:UQ1A.240205.004" \
  "ro.build.user:android-build" \
  "ro.build.host:abfarm-release-2004" \
  "ro.build.description:${DEVICE}-user 14 UQ1A.240205.004 11269751 release-keys" \
  "ro.build.fingerprint:$FP" \
  "ro.system.build.fingerprint:$FP" \
  "ro.system.build.type:user" \
  "ro.system.build.tags:release-keys" \
  "ro.system_ext.build.fingerprint:$FP" \
  "ro.system_ext.build.type:user" \
  "ro.system_ext.build.tags:release-keys" \
  "ro.product.build.fingerprint:$FP" \
  "ro.product.build.type:user" \
  "ro.product.build.tags:release-keys" \
  "ro.vendor.build.fingerprint:$FP" \
  "ro.vendor.build.type:user" \
  "ro.vendor.build.tags:release-keys" \
  "ro.odm.build.fingerprint:$FP" \
  "ro.odm.build.type:user" \
  "ro.odm.build.tags:release-keys" \
  "ro.boot.verifiedbootstate:green" \
  "ro.boot.vbmeta.device_state:locked" \
  "ro.boot.flash.locked:1" \
  "ro.boot.veritymode:enforcing" \
  "ro.secureboot.lockstate:locked" \
  "sys.oem_unlock_allowed:0"
do
  k="${p%%:*}"
  v="${p#*:}"
  set_p "$k" "$v"
done
