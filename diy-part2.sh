#!/bin/bash
#
# OpenWrt DIY script part 2 (After Update feeds)
# v3（纯官方源码 v25.12.6，不编 dae）：
#   1. package/luci-app-sing-box  lauyv/luci-app-sing-box（含从官方 ipk 提取的 zashboard）
#   2. package/mesh11sd           immortalwrt/packages 的 mesh11sd（有线回程 mesh）
#   3. 把 filogic 默认 wpad 换成 wpad-mesh-mbedtls（802.11s 必需）
set -euo pipefail

LSB_VER="0.4.7"

msg() { echo -e "\033[36m[diy-part2] $*\033[0m"; }

msg "工作目录: $(pwd)"

################ 0. 仓库根的 package/ 拷进构建树 ################
# workflow 只把 files/ 与 .config 搬进 openwrt/，仓库自带的 package/ 不会自动进去
if [ -n "${GITHUB_WORKSPACE:-}" ] && [ -d "$GITHUB_WORKSPACE/package" ]; then
  msg "拷贝仓库根 package/ -> openwrt/package/"
  cp -a "$GITHUB_WORKSPACE/package/." package/
fi

################ 1. luci-app-sing-box（lauyv）################
msg "拉取 lauyv/luci-app-sing-box v${LSB_VER}"
rm -rf /tmp/lsb package/luci-app-sing-box
git clone --depth 1 https://github.com/lauyv/luci-app-sing-box.git /tmp/lsb
cp -a /tmp/lsb package/luci-app-sing-box
rm -rf package/luci-app-sing-box/.git package/luci-app-sing-box/.github
# 25.12 官方源没有独立的 flock 包，脚本本身有 flock_missing 降级
sed -i 's# +flock##' package/luci-app-sing-box/Makefile
# 上游 Makefile 未定义版本号，显式补上
sed -i "1i PKG_VERSION:=${LSB_VER}" package/luci-app-sing-box/Makefile

msg "从官方 ipk 提取 zashboard 静态资源（仓库不存构建产物）"
rm -rf /tmp/lsbx && mkdir -p /tmp/lsbx
curl -fsSL --retry 3 --retry-delay 2 -o /tmp/lsb.ipk \
  "https://github.com/lauyv/luci-app-sing-box/releases/download/v${LSB_VER}/luci-app-sing-box_${LSB_VER}-r1_all.ipk"
ar p /tmp/lsb.ipk data.tar.gz | tar -xz -C /tmp/lsbx ./www/luci-static/sing-box
mkdir -p package/luci-app-sing-box/htdocs/luci-static
cp -a /tmp/lsbx/www/luci-static/sing-box package/luci-app-sing-box/htdocs/luci-static/
test -s package/luci-app-sing-box/htdocs/luci-static/sing-box/dashboard/index.html \
  || { echo "FATAL: dashboard index.html missing"; exit 1; }
du -sh package/luci-app-sing-box/htdocs

################ 2. 有线 mesh：mesh11sd + wpad-mesh ################
msg "vendor immortalwrt/packages 的 net/mesh11sd"
rm -rf /tmp/iwmm package/mesh11sd
git clone --depth 1 --filter=blob:none --sparse \
  https://github.com/immortalwrt/packages.git /tmp/iwmm
git -C /tmp/iwmm sparse-checkout set net/mesh11sd
cp -a /tmp/iwmm/net/mesh11sd package/mesh11sd
grep -nE 'PKG_VERSION:=|^include|DEPENDS' package/mesh11sd/Makefile | head -5

# filogic 的 DEFAULT_PACKAGES 写死 wpad-basic-mbedtls，802.11s 建不了 mesh 接口，
# 必须换成 wpad-mesh-mbedtls（不能只靠 .config 关，DEFAULT_PACKAGES 是强制的）
msg "替换 filogic 默认 wpad 为 wpad-mesh-mbedtls"
sed -i 's/wpad-basic-mbedtls/wpad-mesh-mbedtls/' target/linux/mediatek/filogic/target.mk
grep -n 'wpad' target/linux/mediatek/filogic/target.mk

msg "最终 package/ 目录："
ls -d package/luci-app-sing-box package/mesh11sd
