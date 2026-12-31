# ReDroid US Location Guardian (Android 14) — VPS IP 送中修复与美区 IP 养护终端

基于 **ReDroid Android 14 (`x86_64`)** 打造的轻量级、无 `mock` 痕迹的**美区原生定位守护与 IP 养护容器**，专门用于解决美国/海外 VPS 出现的 **Google IP 送中**（被 Google 误判为中国大陆导致 Gemini / YouTube Premium / Google 搜索异常）问题，以及日常 **IP 养护（养 IP）** 与 **Google 定位纠偏**。

在完全隔离物理 Wi-Fi / 蓝牙 / 基站扫描（Docker 容器天然无无线射频硬件）的前提下，通过**原生 GNSS 2.1 HAL 二进制补丁（含实时 UTC 时间戳）** + **最新 Chromium SystemWebView 159** + **Pixel 8 Pro (`husky`) 属性伪装** + **Magisk / ReZygisk / PlayIntegrityFix**，持续向 Google Play Services（GMS）、Google Maps、Google App 与浏览器提供稳定、真实、无 `isMock` 标志的美区居民区 GPS 坐标与白天低频活跃流量，实现自动化美区 IP 养护与防送中。

> **建议 GitHub Repository Topics 标签**：`redroid` `ip-guardian` `ip送中` `ip养护` `google-location` `android-docker` `gnss-hal` `magisk` `vps`

---

## 适用场景

- **VPS IP 送中修复 / 拉回**：海外 VPS 被 Google 误判为 `China`（送中），通过持续、低频、真实的登录态美区 GPS 定位与 Google 生态流量辅助恢复归属地；
- **干净美区 IP 长期养护（防送中）**：7×24 轻量挂机（约 2% CPU / 1.3 GB 内存），稳定维持美国居民区定位信号，防止干净 IP 被国内设备关联带偏送中；
- **替代闲置老旧安卓实体机**：无需插电、无电池鼓包风险、无物理 Wi-Fi/基站泄漏国内 BSSID/基站信息的隐患。

---

## 效果展示

<table>
  <tr>
    <td align="center"><b>Google Maps 原生蓝点定位</b></td>
    <td align="center"><b>Google App 精确位置与天气</b></td>
    <td align="center"><b>浏览器 Google 搜索定位</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/google-maps-gps.png" width="240" alt="Google Maps Culver City GPS" /></td>
    <td align="center"><img src="docs/images/google-app-search.png" width="240" alt="Google App Downtown Culver City" /></td>
    <td align="center"><img src="docs/images/browser-search.png" width="240" alt="Browser Google Search Culver City" /></td>
  </tr>
</table>

---

## 核心特性

- **原生无 `mock` GPS 注入（不依赖开发者模拟定位或 Xposed 定位模块）**
  - 直接移植 AOSP `android.hardware.gnss@2.1-service` 及 8 个 vendor linker 命名空间依赖库；
  - 通过 [`patch_gnss.py`](patch_gnss.py) 自动修补目标经纬度，并在 `getMockLocationV2_0`（`0xe670`）内联写入 93 字节 `x86_64` 机器码调用 `SYS_clock_gettime(CLOCK_REALTIME)`，彻底解决 AOSP 默认硬编码时间戳（`1519930775453`）导致 GMS `FusedLocationProvider` 静默丢弃后续定位的问题；
  - 配套 [`GnssKeepAlive`](src/gnss_keepalive/GnssKeepAlive.java) 以 `system` UID 持续保活 `gps` 与 `fused`，确保 Google Search / 浏览器等 `BALANCED` 精度请求随时获取最新坐标。
- **Android 14 + 最新 Chromium WebView（解决 Linux 6.18 无 `/dev/ashmem` 闪退与登录人机验证卡死）**
  - 宿主机高版本内核（如 Linux 6.18）移除了 `/dev/ashmem`，在 Android 13 上无法升级 Chromium 130+，导致旧版 WebView 125 在 Google 登录人机验证处无限转圈；
  - 升级至 **Android 14（SDK 34）** 后 Chromium 原生走 `memfd`，可直接替换为 LineageOS 官方最新 `x86_64` `webview.apk`（如 `159.0.8154.80`），并从 Play 商店直接安装官方 **Google Chrome** 浏览器。
- **Pixel 8 Pro (`husky`) 设备与 `release-keys` 一致性伪装（与 Android 14 原生同期对齐）**
  - 开机 `post-fs-data` 阶段通过 [`pixel8pro_prop.sh`](assets/system/bin/pixel8pro_prop.sh) 统一改写 `ro.product.*`、`ro.soc.model=Tensor G3`、`ro.build.type=user`、`ro.build.tags=release-keys`、`ro.build.fingerprint` 与 `ro.boot.verifiedbootstate=green`，并附带 `pixel_experience_2023..2025_midyear.xml`。
- **低资源占用 & 白天低频自然活跃**
  - 长期挂机实测仅占用约 **2% CPU（~0.02 核）** 与 **1.3 GB 内存**；
  - 内置 [`us_google_wakeup.sh`](assets/system/etc/us_guardian/us_google_wakeup.sh)，仅在目标美区当地时间 `09:00–21:59`、确认 `tun0` 在线且出口 `loc=US` 时随机抖动触发，每天最多 3 次、间隔 ≥ 3 小时。
- **IPv6 ADB 转发与零 IPv6 泄漏**
  - 通过纯 IPv4 桥接网络 `redroid-v4` 解决 Android `netd` 清空 Docker 容器静态 IPv6 导致 `[::]:5555` 转发失败的问题。

---

## 目录结构

```text
redroid-us-guardian/
├── Dockerfile                          # Android 14 成品镜像构建文件
├── build.sh                            # 一键按目标坐标/时区修补 HAL 并构建镜像
├── patch_gnss.py                       # GNSS 2.1 HAL 经纬度 + 实时 UTC 时间戳补丁脚本
├── docker-compose.yml                  # 推荐运行编排（含 redroid-v4 网络）
├── scripts/
│   └── prepare_assets.sh               # 自动提取 HAL/依赖库并下载官方 WebView 与模块
├── src/
│   └── gnss_keepalive/
│       └── GnssKeepAlive.java          # GPS + FUSED 保活守护源码
└── assets/
    ├── system/
    │   ├── bin/
    │   │   ├── gnss_keepalive.sh
    │   │   ├── pixel8pro_prop.sh
    │   │   └── us_guardian_init.sh
    │   ├── etc/
    │   │   ├── init/us_guardian.rc
    │   │   └── us_guardian/
    │   │       ├── rz_monitor.sh
    │   │       ├── us_google_wakeup.sh
    │   │       └── us_google_wakeup_daemon.sh
    │   ├── framework/gnss_keepalive.dex
    │   └── product/etc/sysconfig/pixel_experience_*.xml
    └── vendor/
        └── etc/
            ├── init/android.hardware.gnss@2.1-service.rc
            └── vintf/manifest/android.hardware.gnss@2.1-service.xml
```

---

## 环境要求

- **宿主机**：`x86_64` Linux（需内核启用 `binder_linux`；Linux 6.x+ 无需 `ashmem_linux`，Android 14 原生使用 `memfd`）
- **工具**：Docker（启用 BuildKit）、Python 3、`curl`、`git`、`lzip`
- **磁盘空间**：构建基础镜像 + 成品镜像约需 8~10 GB 可用空间

---

## 完整构建与部署步骤

### 第一步：使用 `redroid-script` 构建 Android 14 基础镜像（含 Magisk + MindTheGapps）

ReDroid 官方基础镜像默认不包含 Google 服务（GMS）和 Root，本项目依赖 [`ayasa520/redroid-script`](https://github.com/ayasa520/redroid-script) 生成带有 **MindTheGapps** 和 **Magisk** 的基础镜像 `redroid/redroid:14.0.0_mindthegapps_magisk`。

```bash
# 1. 安装依赖并克隆 redroid-script
sudo apt update && sudo apt install -y git lzip python3-venv
git clone --depth 1 https://github.com/ayasa520/redroid-script.git
cd redroid-script

# 2. 创建 Python 虚拟环境并安装脚本依赖
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt

# 3. 构建 Android 14 + Magisk + MindTheGapps 基础镜像
sudo .venv/bin/python redroid.py -a 14.0.0 -m -mtg
```

**参数说明**：
- `-a 14.0.0`：指定基于 `redroid/redroid:14.0.0-latest` 构建 Android 14 镜像（不建议使用 `13.0.0`，否则高版本内核下无法升级新版 WebView/Chrome；`16.0.0` 目前尚无官方 `x86_64` MindTheGapps 且已弃用 HIDL GNSS HAL）。
- `-m`：集成 Magisk（用于 `resetprop` 属性伪装与模块管理）。
- `-mtg`：集成 MindTheGapps（轻量级 Google Play Services + Play Store + Google App）。
- 如需支持纯 ARM 应用，可额外追加 `-n`（libndk）或 `-i`（libhoudini），本项目全栈均使用原生 `x86_64` 应用，**无需**转译层。

构建完成后，确认本地已出现基础镜像：
```bash
sudo docker images redroid/redroid
# 应看到 redroid/redroid:14.0.0_mindthegapps_magisk
```

> **提示**：如遇到 Docker Hub 拉取缓慢，可提前在 `/etc/docker/daemon.json` 配置国内镜像加速源，或先手动 `docker pull redroid/redroid:14.0.0-latest` 后再运行 `redroid.py`。

---

### 第二步：拉取二进制依赖资产

本仓库不直接提交大体积第三方二进制文件，请运行脚本自动从官方源准备：

```bash
git clone https://github.com/gyhua96/redroid-us-guardian.git
cd redroid-us-guardian

# 自动提取 GNSS 2.1 HAL + 8 个 vendor 依赖库，并下载最新 LineageOS WebView、ReZygisk、Vector、PIF、v2rayNG
sudo bash scripts/prepare_assets.sh
```

---

### 第三步：按目标城市坐标与时区构建成品镜像

`build.sh` 支持自定义镜像标签、WGS-84 经纬度（请选择目标 VPS 所在城市的**普通居民区街区**，避免选在机房门口、水域或荒地）以及 IANA 时区：

```bash
# 示例 1：默认洛杉矶（Culver City 居民区）
sudo bash build.sh redroid/us-guardian:14.0.0-la 34.0219 -118.3965 America/Los_Angeles

# 示例 2：圣路易斯（居民区）
sudo bash build.sh redroid/us-guardian:14.0.0-stl 38.6270 -90.1994 America/Chicago
```

---

### 第四步：启动容器并完成首次初始化

推荐使用 `docker-compose.yml` 启动（自动创建纯 IPv4 桥接网络 `redroid-v4`）：

```bash
# 如自定义了镜像名，先修改 docker-compose.yml 中的 image 字段
sudo docker compose up -d
```

或使用 `docker run`：

```bash
sudo docker network create --driver bridge redroid-v4
sudo docker run -d --name us-guardian-14 --privileged --restart unless-stopped \
  --network redroid-v4 \
  -p 5555:5555 \
  redroid/us-guardian:14.0.0-la \
  androidboot.redroid_width=720 \
  androidboot.redroid_height=1280 \
  androidboot.redroid_fps=60 \
  androidboot.redroid_gpu_mode=guest
```

首次启动时，`us_guardian_init.sh` 会自动安装 `ReZygisk`、`Vector`、`PlayIntegrityFix`（开启 `spoofProvider=true`）以及 `v2rayNG`。**等待约 40 秒后重启一次容器**使 Zygisk 模块生效：

```bash
sudo docker restart us-guardian-14
```

---

### 第五步：连接 ADB / 投屏并配置代理与账号

```bash
adb connect <宿主机IP>:5555
scrcpy -s <宿主机IP>:5555
```

1. **配置全局代理（`v2rayNG`）**：
   - 导入你的目标美区节点，开启全局模式（切勿绕过 `com.google.android.gms`）并启动 VPN；
   - 验证出口 IP 100% 命中目标 VPS。
2. **登录美区 Google 小号 & 安装官方应用**：
   - 在 Play 商店登录专用美区 Google 小号；
   - **重要**：在 Play 商店中将 MindTheGapps 内置的旧版 `Google` App 更新至最新版（新版才会向 Google 搜索附带精确 GPS 位置），并直接从 Play 商店安装官方 **Google Chrome** 与 **Google Maps**；
   - 在 Chrome 中访问 `https://www.google.com` 时，按提示允许定位权限即可同步使用美区精准 GPS 位置（`us_guardian_init.sh` 已自动为 `com.android.chrome` 授予系统定位权限）。
3. **保存含账号状态的个人快照（可选）**：
   - 若未使用宿主机 `-v ./data:/data` 挂载，可用 `docker commit us-guardian-14 redroid/us-guardian:14.0.0-snapshot` 保存完整已登录状态（**切勿将含个人账号数据的快照推送到公开仓库**）。

---

## 验收检查命令

```bash
# 1. 验证机型、Android 版本、WebView 版本与时区
adb shell "getprop ro.build.version.release; getprop ro.product.model; getprop persist.sys.timezone"
adb shell "dumpsys webviewupdate | grep 'Current WebView package'"

# 2. 验证原生 GNSS 与 GMS Fused 实时定位（确认无 mock 标志且 et= 持续刷新）
adb shell "dumpsys location | grep -E 'gps provider:|fused provider:|last location=' | head -n 8"

# 3. 验证核心后台守护进程在线
adb shell "ps -ef | grep -E 'magiskd|gnss@2.1|GnssKeepAlive|us_google_wakeup|v2ray' | grep -v grep"

# 4. 验证出口 IP（非 root 走 tun0）
adb shell "(printf 'GET /ip HTTP/1.1\r\nHost: api.ip.sb\r\nConnection: close\r\n\r\n'; sleep 3) | toybox nc -w 5 api.ip.sb 80 | tail -n 2"
```

---

## 常见问题（FAQ）

1. **为什么不用 Android 13 或 Android 16？**
   - **Android 13**：在 Linux 6.18 等移除了 `/dev/ashmem` 的宿主机内核上，无法运行 Chromium 130+，导致内置 WebView 125 在 Google 登录人机验证处无限转圈；
   - **Android 16**：目前社区尚无官方 `MindTheGapps-16.0.0-x86_64` 包，且 Android 16 弃用了 HIDL GNSS HAL（需重写为 AIDL）。**Android 14** 是当前 `x86_64` 生态最均衡稳定的版本。
2. **为什么 Google App 搜索仍显示原 IP 归属地？**
   - 请确保已在 Play 商店将 `Google` App 更新至最新版，且已授予精确位置权限（`us_guardian_init.sh` 已自动授予）；另外在 ReDroid 无物理 Wi-Fi/基站硬件的环境下，可开启 `Settings → Location → Location services → Google Location Accuracy`（容器内 `network: null`，不会泄漏周边 Wi-Fi）。
3. **宿主机有公网 IPv6 时，为什么外网 IPv6 连不上 ADB？**
   - 默认支持 IPv6 的 Docker `bridge` 网络会给容器分配静态 IPv6，但 Android 启动时 `netd` 会清空 `eth0` 的静态 IPv6 导致转发丢包。使用本仓库 `docker-compose.yml` 中的纯 IPv4 桥接网络 `redroid-v4` 即可让宿主机 `[::]:5555` 正常转发至容器 IPv4 `:5555`。
4. **安全警告**
   - ReDroid 默认 `ro.adb.secure=0`（免密钥认证），**切勿将 `5555` 端口直接暴露在公网 IPv4 或公网 IPv6 上**；请务必通过防火墙/路由器限制仅允许内网或 WireGuard/Tailscale 访问。

---

## 致谢与上游项目

- [remote-android/redroid-doc](https://github.com/remote-android/redroid-doc)
- [ayasa520/redroid-script](https://github.com/ayasa520/redroid-script)
- [LineageOS/android_external_chromium-webview_prebuilt_x86_64](https://github.com/LineageOS/android_external_chromium-webview_prebuilt_x86_64)
- [PerformanC/ReZygisk](https://github.com/PerformanC/ReZygisk) / [JingMatrix/Vector](https://github.com/JingMatrix/Vector) / [KOWX712/PlayIntegrityFix](https://github.com/KOWX712/PlayIntegrityFix)
- [2dust/v2rayNG](https://github.com/2dust/v2rayNG)

## License

[MIT](LICENSE)
