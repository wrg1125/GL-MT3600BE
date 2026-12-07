{
  "log": {
    "level": "info",
    "timestamp": true
  },
  "dns": {
    "servers": [
      {
        "tag": "dns-cn",
        "type": "https",
        "server": "223.5.5.5",
        "tls": {
          "enabled": true,
          "server_name": "dns.alidns.com"
        }
      },
      {
        "tag": "dns-proxy",
        "type": "https",
        "server": "1.1.1.1",
        "detour": "proxy",
        "domain_strategy": "ipv4_only"
      },
      {
        "tag": "dns-lan",
        "type": "udp",
        "server": "10.0.0.1",
        "detour": "direct"
      }
    ],
    "rules": [
      {
        "domain_suffix": [
          "px.ads.linkedin.com",
          "analytics.twitter.com",
          "ads.tiktok.com",
          "pixel.advertising.com",
          "ups.analytics.yahoo.com",
          "mon.byteoversea.com"
        ],
        "action": "predefined",
        "rcode": "NXDOMAIN"
      },
      {
        "rule_set": ["ads", "ads-cn"],
        "action": "predefined",
        "rcode": "NXDOMAIN"
      },
      {
        "domain": [
          "mapi.m.jd.com", "api.m.jd.com", "item.m.jd.com", "kepler.jd.com",
          "janapi.jd.com", "cdnware.jd.com", "m.jd.com", "wq.jd.com",
          "img2.360buyimg.com", "mobilegw.alipay.com", "mclient.alipay.com",
          "mgw.alipay.com", "render.alipay.com", "excashier.alipay.com",
          "securitycore.alipay.com", "openmonitor.alipay.com", "gw.alipayobjects.com",
          "mp.weixin.qq.com", "res.wx.qq.com", "long.weixin.qq.com", "cashier.95516.com"
        ],
        "domain_suffix": ["360buyimg.com", "alipayobjects.com", "alicdn.com"],
        "server": "dns-cn"
      },
      {
        "domain": ["graph.facebook.com", "connect.facebook.net", "snap.licdn.com"],
        "server": "dns-proxy"
      },
      {
        "domain_suffix": [".lan", ".local", ".localdomain", ".arpa", ".home", ".internal"],
        "server": "dns-lan"
      },
      {
        "rule_set": ["geosite-cn"],
        "query_type": ["AAAA"],
        "server": "dns-cn"
      },
      {
        "domain_suffix": [".cn"],
        "query_type": ["AAAA"],
        "server": "dns-cn"
      },
      {
        "rule_set": ["geosite-cn"],
        "server": "dns-cn"
      },
      {
        "domain_suffix": [".cn"],
        "server": "dns-cn"
      },
      {
        "rule_set": ["geosite-geolocation-!cn"],
        "server": "dns-proxy"
      }
    ],
    "final": "dns-proxy",
    "strategy": "ipv4_only"
  },
  "inbounds": [
    {
      "tag": "redirect-in",
      "type": "redirect",
      "listen": "0.0.0.0",
      "listen_port": 12345
    },
    {
      "tag": "dns-in",
      "type": "direct",
      "listen": "10.0.0.4",
      "listen_port": 53
    },
    {
      "tag": "socks-in",
      "type": "socks",
      "listen": "127.0.0.1",
      "listen_port": 1080
    }
  ],
  "outbounds": [
    {
      "tag": "proxy",
      "type": "selector",
      "outbounds": ["aws-tokyo", "direct"],
      "default": "aws-tokyo"
    },
    {
      "tag": "aws-tokyo",
      "type": "hysteria2",
      "server": "13.192.222.139",
      "server_port": 443,
      "password": "__AWS_PW__",
      "tls": {
        "enabled": true,
        "server_name": "www.bing.com",
        "insecure": true
      }
    },
    {
      "tag": "direct",
      "type": "direct",
      "bind_interface": "br-lan"
    }
  ],
  "route": {
    "rule_set": [
      {
        "tag": "geosite-cn",
        "type": "local",
        "format": "binary",
        "path": "/etc/sing-box/ruleset/geosite-cn.srs"
      },
      {
        "tag": "geoip-cn",
        "type": "local",
        "format": "binary",
        "path": "/etc/sing-box/ruleset/geoip-cn.srs"
      },
      {
        "tag": "geosite-geolocation-!cn",
        "type": "local",
        "format": "binary",
        "path": "/etc/sing-box/ruleset/geosite-geolocation-!cn.srs"
      },
      {
        "tag": "ads",
        "type": "local",
        "format": "binary",
        "path": "/etc/sing-box/ruleset/oisd-big.srs"
      },
      {
        "tag": "ads-cn",
        "type": "local",
        "format": "binary",
        "path": "/etc/sing-box/ruleset/ads-cn.srs"
      }
    ],
    "rules": [
      {
        "action": "sniff"
      },
      {
        "domain": ["graph.facebook.com", "connect.facebook.net", "snap.licdn.com"],
        "outbound": "proxy"
      },
      {
        "domain": [
          "mapi.m.jd.com", "api.m.jd.com", "item.m.jd.com", "kepler.jd.com",
          "janapi.jd.com", "cdnware.jd.com", "m.jd.com", "wq.jd.com",
          "img2.360buyimg.com", "mobilegw.alipay.com", "mclient.alipay.com",
          "mgw.alipay.com", "render.alipay.com", "excashier.alipay.com",
          "securitycore.alipay.com", "openmonitor.alipay.com", "gw.alipayobjects.com",
          "mp.weixin.qq.com", "res.wx.qq.com", "long.weixin.qq.com", "cashier.95516.com"
        ],
        "domain_suffix": ["360buyimg.com", "alipayobjects.com", "alicdn.com"],
        "outbound": "direct"
      },
      {
        "domain_suffix": [
          "px.ads.linkedin.com",
          "analytics.twitter.com",
          "ads.tiktok.com",
          "pixel.advertising.com",
          "ups.analytics.yahoo.com",
          "mon.byteoversea.com"
        ],
        "action": "reject"
      },
      {
        "rule_set": ["ads", "ads-cn"],
        "action": "reject"
      },
      {
        "ip_cidr": ["13.192.222.139/32", "223.5.5.5/32", "1.1.1.1/32"],
        "outbound": "direct"
      },
      {
        "inbound": ["dns-in"],
        "action": "hijack-dns"
      },
      {
        "protocol": "dns",
        "action": "hijack-dns"
      },
      {
        "domain": ["dot.pub", "doh.pub", "dns.alidns.com"],
        "outbound": "direct"
      },
      {
        "ip_is_private": true,
        "outbound": "direct"
      },
      {
        "rule_set": ["geosite-cn", "geoip-cn"],
        "outbound": "direct"
      },
      {
        "rule_set": ["geosite-geolocation-!cn"],
        "outbound": "proxy"
      }
    ],
    "final": "proxy",
    "auto_detect_interface": true,
    "default_domain_resolver": "dns-cn"
  },
  "experimental": {
    "cache_file": {
      "enabled": true,
      "path": "/etc/sing-box/cache.db"
    },
    "clash_api": {
      "external_controller": "0.0.0.0:9090",
      "secret": "__CLASH_SECRET__"
    }
  }
}
