#!/usr/bin/env bash
# 一次性回填历史日K数据到 data/<code>.csv（前复权，约640个交易日）
# 已记录的日期不会被覆盖；历史行的成交额/换手率/PE/PB 为空
set -euo pipefail
cd "$(dirname "$0")/.."

STOCKS=("sz002261" "sh601138" "sz000063" "sz002156" "sz002230" "sz002415" "sz002403" "sz002029" "sz002242" "sz002969" "sz002297" "sz002241" "sh603660" "sh600936" "sz000995" "sh600036" "sh600030" "sz000858" "sz000651" "sh600276" "sz000625" "sh601012" "sh600584" "sz000977" "sh601899" "sh600760" "sz002747" "sz002050" "sh601857" "sh603319" "sz300006" "sh600936")
DATA_DIR="data"
mkdir -p "$DATA_DIR"

backfill() {
  local fullcode="$1"
  local csv="$DATA_DIR/${fullcode}.csv"
  local code="${fullcode#sz}"; code="${code#sh}"
  local name json

  name=$(curl -s --max-time 15 "https://qt.gtimg.cn/q=${fullcode}" | iconv -f GBK -t UTF-8//IGNORE | awk -F'~' '{print $2}')

  # 腾讯K线接口: 每行 [日期, 开, 收, 高, 低, 成交量(手)]
  json=$(curl -s --max-time 20 "https://web.ifzq.gtimg.cn/appstock/app/fqkline/get?param=${fullcode},day,,,640,qfq")
  if [[ "$json" != *'"day"'* && "$json" != *'day"'* ]]; then
    echo "  [FAIL] ${fullcode} 历史数据获取失败"; return 1
  fi

  # 解析并计算 prev_close / 涨跌幅 / 振幅
  echo "$json" | grep -oE '\["[0-9]{4}-[0-9]{2}-[0-9]{2}"[^]]*\]' \
    | sed 's/^\[//; s/\]$//' | tr -d '"' \
    | awk -F',' -v name="$name" -v code="$code" -v OFS=',' '
      {
        # 原始字段: 日期,开,收,高,低,量
        d=$1; o=$2; c=$3; h=$4; l=$5; v=$6
        gsub(/-/,"",d)
        if (prev > 0) {
          chg = sprintf("%.2f", (c - prev) / prev * 100)
          amp = sprintf("%.2f", (h - l) / prev * 100)
        } else { chg = ""; amp = "" }
        print d, name, code, o, h, l, c, prev, chg, v, "", "", "", "", amp
        prev = c
      }' > /tmp/hist_${code}.csv

  # 与已有数据合并：保留已有行，补入缺失日期，按日期排序
  if [[ ! -f "$csv" ]]; then
    echo "date,name,code,open,high,low,close,prev_close,change_pct,volume_hand,amount_wan,turnover_pct,pe,pb,amplitude_pct" > "$csv"
  fi
  awk -F',' 'NR==FNR { old[$1]=$0; next } !($1 in old) { print }' "$csv" /tmp/hist_${code}.csv \
    >> /tmp/merge_${code}.csv
  { head -n 1 "$csv"; tail -n +2 "$csv"; cat /tmp/merge_${code}.csv; } \
    | awk -F',' 'NR==1 || !seen[$1]++' > /tmp/all_${code}.csv
  { head -n 1 /tmp/all_${code}.csv; tail -n +2 /tmp/all_${code}.csv | sort -t',' -k1,1 -s; } > "$csv"
  rm -f /tmp/hist_${code}.csv /tmp/merge_${code}.csv

  echo "  [OK]   ${fullcode} 共 $(($(wc -l < "$csv") - 1)) 个交易日，最新: $(tail -n 1 "$csv")"
}

echo "历史数据回填 $(date '+%Y-%m-%d %H:%M:%S')"
for s in "${STOCKS[@]}"; do
  backfill "$s"
done
