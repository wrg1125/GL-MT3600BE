#!/bin/bash
#
# OpenWrt DIY script part 2 (After Update feeds)
# 纯官方源码（openwrt/openwrt v25.12.6）+ 三个本地包：
#   1. package/dae-prebuilt       dae v2.1.3 官方预编译 arm64 二进制 + geoip/geosite
#   2. package/luci-app-dae       immortalwrt/luci 的 dae LuCI 界面（纯 LuCI 文件）
#   3. package/luci-app-sing-box  lauyv/luci-app-sing-box（含从官方 ipk 提取的 zashboard）
set -euo pipefail

DAE_VER="2.1.3"
LSB_VER="0.4.7"

msg() { echo -e "\033[36m[diy-part2] $*\033[0m"; }

msg "工作目录: $(pwd)"

################ 0. 仓库根的 package/ 拷进构建树 ################
# workflow 只把 files/ 与 .config 搬进 openwrt/，仓库自带的 package/ 不会自动进去
if [ -n "${GITHUB_WORKSPACE:-}" ] && [ -d "$GITHUB_WORKSPACE/package" ]; then
  msg "拷贝仓库根 package/ -> openwrt/package/"
  cp -a "$GITHUB_WORKSPACE/package/." package/
  ls -l package/dae-prebuilt/Makefile
fi

################ 1. dae 预编译二进制 ################
msg "下载 dae v${DAE_VER} arm64 预编译包"
mkdir -p package/dae-prebuilt/files /tmp/dae-x
curl -fsSL --retry 3 --retry-delay 2 -o /tmp/dae.tar.xz \
  "https://github.com/daeuniverse/dae/releases/download/v${DAE_VER}/dae-linux-arm64.tar.xz"
rm -rf /tmp/dae-x && mkdir -p /tmp/dae-x
tar -xJf /tmp/dae.tar.xz -C /tmp/dae-x
install -m 0755 /tmp/dae-x/usr/bin/dae                package/dae-prebuilt/files/dae
install -m 0644 /tmp/dae-x/usr/share/dae/geoip.dat    package/dae-prebuilt/files/geoip.dat
install -m 0644 /tmp/dae-x/usr/share/dae/geosite.dat  package/dae-prebuilt/files/geosite.dat
[ -s package/dae-prebuilt/files/dae ] || { echo "FATAL: dae binary missing"; exit 1; }
ls -l package/dae-prebuilt/files/

################ 2. luci-app-dae（immortalwrt/luci）################
msg "拉取 immortalwrt/luci 的 luci-app-dae"
rm -rf /tmp/iwluci package/luci-app-dae
git clone --depth 1 --filter=blob:none --sparse \
  https://github.com/immortalwrt/luci.git /tmp/iwluci
git -C /tmp/iwluci sparse-checkout set applications/luci-app-dae
cp -a /tmp/iwluci/applications/luci-app-dae package/luci-app-dae
# 目录位置变了：include 路径改成 feeds 里的 luci.mk
sed -i 's#include ../../luci.mk#include $(TOPDIR)/feeds/luci/luci.mk#' package/luci-app-dae/Makefile
# dae / dae-geoip / dae-geosite 全部由本地 dae 包提供（PROVIDES）
sed -i 's#^LUCI_DEPENDS:=.*#LUCI_DEPENDS:=+dae#' package/luci-app-dae/Makefile
grep -E 'LUCI_DEPENDS|include .*luci\.mk' package/luci-app-dae/Makefile

################ 3. luci-app-sing-box（lauyv）################
msg "拉取 lauyv/luci-app-sing-box v${LSB_VER}"
rm -rf /tmp/lsb package/luci-app-sing-box
git clone --depth 1 https://github.com/lauyv/luci-app-sing-box.git /tmp/lsb
cp -a /tmp/lsb package/luci-app-sing-box
rm -rf /package/luci-app-sing-box/.git 2>/dev/null || true
rm -rf package/luci-app-sing-box/.git package/luci-app-sing-box/.github
# 25.12 官方源没有独立的 flock 包；busybox 已开 FLOCK applet（CONFIG_BUSYBOX_CONFIG_FLOCK）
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

msg "完成，本地包清单："
ls -d package/dae-prebuilt package/luci-app-dae package/luci-app-sing-box

################ 4. 有线 mesh：mesh11sd + wpad-mesh ################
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
ls -d package/dae-prebuilt package/luci-app-dae package/luci-app-sing-box package/mesh11sd
