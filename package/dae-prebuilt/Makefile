# dae 预编译包（GL-MT3600BE / aarch64）
#
# 官方 v2.1.3 发布的是静态链接 arm64 二进制 + geoip/geosite 数据，
# 二进制与数据由 diy-part2.sh 从 GitHub release 下载到 files/ 下（不入库）。
# 这里不做任何编译，只安装文件 —— 因此不依赖 LLVM/BPF 工具链，
# 也不需要 bpf-headers（eBPF 目标代码已内嵌在二进制里）。
#
# 为什么不编源码：dae 源码编译需要 bpf-headers + LLVM 21，
# 而 OpenWrt 25.12 官方 releases 不提供预编译 llvm-bpf，
# make 会现编整条 LLVM（Actions 上 +40~90 分钟且易超时）。

include $(TOPDIR)/rules.mk

PKG_NAME:=dae
PKG_VERSION:=2.1.3
PKG_RELEASE:=1
PKG_LICENSE:=AGPL-3.0-only
PKG_MAINTAINER:=Hermes <noreply@localhost>
PKGARCH:=aarch64_cortex-a53

include $(INCLUDE_DIR)/package.mk

define Package/dae
  SECTION:=net
  CATEGORY:=Network
  SUBMENU:=Web Servers/Proxies
  TITLE:=dae - eBPF-based transparent proxy (prebuilt)
  URL:=https://github.com/daeuniverse/dae
  DEPENDS:=+kmod-sched-core +kmod-sched-bpf +kmod-xdp-sockets-diag +kmod-veth +ca-bundle
  PROVIDES:=dae-geoip dae-geosite
endef

define Package/dae/description
  dae, means goose, is a lightweight and high-performance transparent proxy
  solution based on eBPF, running on Linux.

  This variant installs the official upstream static binary release.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
	true
endef

define Package/dae/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(CURDIR)/files/dae $(1)/usr/bin/dae
	$(INSTALL_DIR) $(1)/usr/share/dae
	$(INSTALL_DATA) $(CURDIR)/files/geoip.dat $(1)/usr/share/dae/geoip.dat
	$(INSTALL_DATA) $(CURDIR)/files/geosite.dat $(1)/usr/share/dae/geosite.dat
	$(INSTALL_DIR) $(1)/etc/dae $(1)/etc/config $(1)/etc/init.d
	$(INSTALL_CONF) $(CURDIR)/files/config.dae $(1)/etc/dae/config.dae
	$(INSTALL_CONF) $(CURDIR)/files/dae.config $(1)/etc/config/dae
	$(INSTALL_BIN) $(CURDIR)/files/dae.init $(1)/etc/init.d/dae
endef

define Package/dae/conffiles
/etc/config/dae
/etc/dae/config.dae
endef

$(eval $(call BuildPackage,dae))
