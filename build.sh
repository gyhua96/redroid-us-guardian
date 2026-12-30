#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

TAG="${1:-redroid/us-guardian:14.0.0-build}"
LAT="${2:-34.0219}"
LNG="${3:--118.3965}"
TZ_NAME="${4:-America/Los_Angeles}"
BASE_IMAGE="${5:-redroid/redroid:14.0.0_mindthegapps_magisk}"

# Pre-flight check for binary assets prepared by scripts/prepare_assets.sh
REQUIRED=(
  "assets/system/etc/us_guardian/gnss-hal.pristine"
  "assets/system/product/app/webview/webview.apk"
  "assets/vendor/lib64/android.hardware.gnss@2.1.so"
)
for f in "${REQUIRED[@]}"; do
  if [ ! -f "$f" ]; then
    echo "ERROR: Missing required binary asset: $f"
    echo "Please run: bash scripts/prepare_assets.sh"
    exit 1
  fi
done

echo "[1/3] Patching GNSS 2.1 HAL -> LAT=${LAT}, LNG=${LNG}, TZ=${TZ_NAME}"
python3 patch_gnss.py \
  assets/system/etc/us_guardian/gnss-hal.pristine \
  assets/vendor/bin/hw/android.hardware.gnss@2.1-service \
  "${LAT}" "${LNG}"
printf '%s\n' "${TZ_NAME}" > assets/system/etc/us_guardian/default.tz

echo "[2/3] Building image ${TAG} (base: ${BASE_IMAGE})..."
DOCKER_BUILDKIT=1 docker build \
  --build-arg "BASE_IMAGE=${BASE_IMAGE}" \
  -t "${TAG}" .

echo "[3/3] Done! Image ready: ${TAG}"
