# syntax=docker/dockerfile:1
# ReDroid 14 US Location Guardian
# Base image built via ayasa520/redroid-script (-a 14.0.0 -m -mtg)
ARG BASE_IMAGE=redroid/redroid:14.0.0_mindthegapps_magisk
FROM ${BASE_IMAGE}

# 1. System framework, init scripts, Pixel 8 Pro (husky) spoof & sysconfig XMLs, offline modules & APKs
COPY --chmod=0644 assets/system/framework/gnss_keepalive.dex /system/framework/gnss_keepalive.dex
COPY --chmod=0755 assets/system/bin/gnss_keepalive.sh /system/bin/gnss_keepalive.sh
COPY --chmod=0755 assets/system/bin/us_guardian_init.sh /system/bin/us_guardian_init.sh
COPY --chmod=0755 assets/system/bin/pixel8pro_prop.sh /system/bin/pixel8pro_prop.sh
COPY --chmod=0644 assets/system/etc/init/us_guardian.rc /system/etc/init/us_guardian.rc
COPY --chmod=0644 assets/system/product/etc/sysconfig/ /system/product/etc/sysconfig/
COPY assets/system/etc/us_guardian /system/etc/us_guardian

# 2. Native GNSS 2.1 HAL (patched lat/lng + live CLOCK_REALTIME UTC ms) + Vendor linker libs + VINTF manifest
COPY --chmod=0755 assets/vendor/bin/hw/android.hardware.gnss@2.1-service /vendor/bin/hw/android.hardware.gnss@2.1-service
COPY --chmod=0644 assets/vendor/etc/init/android.hardware.gnss@2.1-service.rc /vendor/etc/init/android.hardware.gnss@2.1-service.rc
COPY --chmod=0644 assets/vendor/etc/vintf/manifest/android.hardware.gnss@2.1-service.xml /vendor/etc/vintf/manifest/android.hardware.gnss@2.1-service.xml
COPY --chmod=0644 assets/vendor/lib64/ /vendor/lib64/

# 3. Up-to-date LineageOS Chromium SystemWebView (x86_64) for modern Google Auth / reCAPTCHA compatibility
COPY --chmod=0644 assets/system/product/app/webview/webview.apk /system/product/app/webview/webview.apk
