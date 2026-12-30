#!/usr/bin/env bash
# Fetch all required binary assets (GNSS 2.1 HAL, vendor libs, LineageOS WebView,
# ReZygisk, Vector, PlayIntegrityFix, v2rayNG, Cromite) from official upstream sources.
set -euo pipefail
cd "$(dirname "$0")/.."

BASE_A14="${BASE_IMAGE:-redroid/redroid:14.0.0_mindthegapps_magisk}"
GNSS_SRC_IMAGE="${GNSS_SRC_IMAGE:-redroid/redroid:11.0.0-latest}"

mkdir -p \
  assets/system/etc/us_guardian/pkg \
  assets/system/product/app/webview \
  assets/vendor/bin/hw \
  assets/vendor/lib64

echo "=== [1/4] Extracting pristine GNSS 2.1 HAL from ${GNSS_SRC_IMAGE} ==="
docker image inspect "${GNSS_SRC_IMAGE}" >/dev/null 2>&1 || docker pull "${GNSS_SRC_IMAGE}"
CID_11=$(docker create "${GNSS_SRC_IMAGE}")
trap 'docker rm -f "${CID_11:-}" "${CID_14:-}" >/dev/null 2>&1 || true' EXIT
docker cp "${CID_11}:/vendor/bin/hw/android.hardware.gnss@2.1-service" \
  assets/system/etc/us_guardian/gnss-hal.pristine
docker rm -f "${CID_11}" >/dev/null
unset CID_11

echo "=== [2/4] Extracting GNSS shared libraries for vendor linker namespace from ${BASE_A14} ==="
if ! docker image inspect "${BASE_A14}" >/dev/null 2>&1; then
  echo "ERROR: Base image ${BASE_A14} not found locally."
  echo "Please build it first using ayasa520/redroid-script (see README.md)."
  exit 1
fi
CID_14=$(docker create "${BASE_A14}")
for lib in \
  android.hardware.gnss@1.0.so \
  android.hardware.gnss@1.1.so \
  android.hardware.gnss@2.0.so \
  android.hardware.gnss@2.1.so \
  android.hardware.gnss.measurement_corrections@1.0.so \
  android.hardware.gnss.measurement_corrections@1.1.so \
  android.hardware.gnss.visibility_control@1.0.so \
  android.hardware.gnss-V2-cpp.so
do
  docker cp "${CID_14}:/system/lib64/${lib}" "assets/vendor/lib64/${lib}" 2>/dev/null || true
done
docker rm -f "${CID_14}" >/dev/null
unset CID_14

echo "=== [3/4] Downloading latest LineageOS Chromium WebView (x86_64) via Git LFS ==="
python3 - <<'PY'
import json, re, urllib.request, subprocess

repo = "LineageOS/android_external_chromium-webview_prebuilt_x86_64"
ptr = urllib.request.urlopen(f"https://raw.githubusercontent.com/{repo}/main/webview.apk", timeout=20).read().decode()
cfg = urllib.request.urlopen(f"https://raw.githubusercontent.com/{repo}/main/.lfsconfig", timeout=20).read().decode()
oid = re.search(r"oid sha256:([0-9a-f]+)", ptr).group(1)
size = int(re.search(r"size (\d+)", ptr).group(1))
lfs_url = re.search(r'url\s*=\s*"?([^"\s]+)"?', cfg).group(1).rstrip("/")

req = urllib.request.Request(
    f"{lfs_url}/objects/batch",
    data=json.dumps({"operation": "download", "transfers": ["basic"], "objects": [{"oid": oid, "size": size}]}).encode(),
    headers={"Accept": "application/vnd.git-lfs+json", "Content-Type": "application/vnd.git-lfs+json", "User-Agent": "git-lfs/3.0"},
)
resp = json.loads(urllib.request.urlopen(req, timeout=20).read().decode())
href = resp["objects"][0]["actions"]["download"]["href"]
print(f"Downloading webview.apk ({size // (1024*1024)} MB)...")
subprocess.check_call(["curl", "-fL", "--retry", "3", "-o", "assets/system/product/app/webview/webview.apk", href])
PY

echo "=== [4/4] Downloading latest official Magisk modules & APKs (x86_64) ==="
python3 - <<'PY'
import json, re, subprocess, urllib.request

def dl_latest(repo: str, pattern: str, out_path: str):
    req = urllib.request.Request(f"https://api.github.com/repos/{repo}/releases/latest", headers={"User-Agent": "curl/8.0"})
    rel = json.loads(urllib.request.urlopen(req, timeout=20).read().decode())
    for a in rel.get("assets", []):
        if re.search(pattern, a["name"], re.I):
            print(f"Downloading {repo} -> {a['name']} ...")
            subprocess.check_call(["curl", "-fL", "--retry", "3", "-o", out_path, a["browser_download_url"]])
            return
    raise RuntimeError(f"No asset matching {pattern!r} in {repo} ({rel.get('tag_name')})")

dl_latest("PerformanC/ReZygisk", r"ReZygisk.*release\.zip$", "assets/system/etc/us_guardian/pkg/ReZygisk-release.zip")
dl_latest("JingMatrix/Vector", r"Vector.*release\.zip$", "assets/system/etc/us_guardian/pkg/Vector-release.zip")
dl_latest("KOWX712/PlayIntegrityFix", r"PlayIntegrityFix.*\.zip$", "assets/system/etc/us_guardian/pkg/PlayIntegrityFix.zip")
dl_latest("2dust/v2rayNG", r"v2rayNG_.*_x86_64\.apk$", "assets/system/etc/us_guardian/pkg/v2rayNG_x86_64.apk")
dl_latest("uazo/cromite", r"^x64_ChromePublic\.apk$", "assets/system/etc/us_guardian/pkg/Cromite_x64.apk")
PY

echo "=== All assets prepared successfully! Now run: bash build.sh ==="
