{
  "log": {
    "level": "info",
    "timestamp": true
  },
  "dns": {
    "servers": [
      {
        "tag": "dns-cn",
        "type": "udp",
        "server": "223.5.5.5"
      },
      {
        "tag": "dns-proxy",
        "type": "https",
        "server": "1.1.1.1",
        "detour": "proxy",
        "domain_strategy": "prefer_ipv4"
      }
    ],
    "rules": [
      {
        "rule_set": ["geosite-ads"],
        "action": "reject"
      },
      {
        "rule_set": ["geosite-cn"],
        "server": "dns-cn"
      },
      {
        "rule_set": ["geosite-geolocation-!cn"],
        "server": "dns-proxy"
      }
    ],
    "final": "dns-cn",
    "strategy": "prefer_ipv4"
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
      "outbounds": ["aws-tokyo", "oracle-jp", "direct"],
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
      "tag": "oracle-jp",
      "type": "hysteria2",
      "server": "138.2.61.50",
      "server_port": 39415,
      "password": "__ORACLE_PW__",
      "up_mbps": 1000,
      "down_mbps": 1000,
      "tls": {
        "enabled": true,
        "server_name": "j.5760576.xyz",
        "alpn": ["h3"],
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
        "tag": "geosite-ads",
        "type": "local",
        "format": "binary",
        "path": "/etc/sing-box/ruleset/geosite-ads.srs"
      }
    ],
    "rules": [
      {
        "action": "sniff"
      },
      {
        "protocol": "dns",
        "action": "hijack-dns"
      },
      {
        "ip_is_private": true,
        "outbound": "direct"
      },
      {
        "rule_set": "geosite-ads",
        "action": "reject"
      },
      {
        "rule_set": "geosite-cn",
        "outbound": "direct"
      },
      {
        "rule_set": "geoip-cn",
        "outbound": "direct"
      },
      {
        "rule_set": "geosite-geolocation-!cn",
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
