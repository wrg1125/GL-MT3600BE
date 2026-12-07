#!/bin/sh
# 每周更新广告 + geo 规则集（GL-MT3600BE / 10.0.0.4）
# 日志：/tmp/update-ruleset.log
# 由 /etc/crontabs/root 每周日 03:00 调用
set -u
cd /etc/sing-box/ruleset || exit 1
LOG=/tmp/update-ruleset.log
echo "=== $(date) start ===" >> "$LOG"

# ---- 1) 广告：oisd big -> source json -> binary srs ----
if curl -4 -fsSL --max-time 180 https://big.oisd.nl/domainswild -o /tmp/oisd.raw 2>>"$LOG"; then
  grep -v '^#' /tmp/oisd.raw | sed 's/^\*\.//' | grep -E '^[A-Za-z0-9._-]+$' | sort -u > /tmp/oisd.doms
  awk 'BEGIN{printf "{\"version\":3,\"rules\":[{\"domain_suffix\":["} {printf "%s\"%s\"", (NR>1?",":""), $0} END{printf "]}]}"}' /tmp/oisd.doms > /tmp/oisd-big.json
  if sing-box rule-set compile /tmp/oisd-big.json -o /tmp/oisd-big.srs.new 2>>"$LOG"; then
    mv -f /tmp/oisd-big.srs.new oisd-big.srs
    echo "oisd ok: $(wc -l < /tmp/oisd.doms) domains" >> "$LOG"
  else
    echo "oisd compile FAILED" >> "$LOG"
  fi
else
  echo "oisd download FAILED" >> "$LOG"
fi

# ---- 2) geo：meta-rules-dat 的 .srs（已是 binary）----
for n in geosite-cn:geo/geosite/cn \
         geoip-cn:geo/geoip/cn \
         "geosite-geolocation-!cn:geo/geosite/geolocation-!cn"; do
  t=${n%%:*}; p=${n#*:}
  if curl -4 -fsSL --max-time 90 -o "/tmp/$t.srs.new" "https://cdn.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@sing/$p.srs" 2>>"$LOG"; then
    mv -f "/tmp/$t.srs.new" "$t.srs"
    echo "$t ok" >> "$LOG"
  else
    echo "$t download FAILED" >> "$LOG"
    rm -f "/tmp/$t.srs.new"
  fi
done

# ---- 3) 校验后重启，失败不动服务 ----
if sing-box check -c /etc/sing-box/config.json 2>>"$LOG"; then
  /etc/init.d/sing-box restart 2>>"$LOG" && echo "sing-box restarted" >> "$LOG"
else
  echo "check FAILED - keep running old instance" >> "$LOG"
fi
echo "=== $(date) done ===" >> "$LOG"
