#!/usr/bin/env bash
# 记录自选股票每日行情到 data/<code>.csv（用于后续涨跌分析）
# 用法: bash scripts/fetch_stock.sh   （收盘后 15:00 运行最佳）
set -euo pipefail
cd "$(dirname "$0")/.."

# 自选股票列表，格式: 市场前缀+代码（sz=深圳, sh=上海），后续加新股票在这里加
STOCKS=("sz002261" "sh601138" "sz000063" "sz002156" "sz002230" "sz002415" "sz002403" "sz002029" "sz002242" "sz002969" "sz002297" "sz002241" "sh603660" "sh600936" "sz000995" "sh600036" "sh600030" "sz000858" "sz000651" "sh600276" "sz000625" "sh601012" "sh600584" "sz000977" "sh601899" "sh600760" "sz002747" "sz002050" "sh601857" "sh603319" "sz300006")
DATA_DIR="data"
mkdir -p "$DATA_DIR"

record() {
  local fullcode="$1"
  local csv="$DATA_DIR/${fullcode}.csv"

  # 腾讯行情接口返回 GBK 编码，需转 UTF-8
  local raw
  raw=$(curl -s --max-time 15 "https://qt.gtimg.cn/q=${fullcode}" | iconv -f GBK -t UTF-8//IGNORE || true)
  if [[ "$raw" != *"~"* ]]; then
    echo "  [FAIL] ${fullcode} 获取失败（网络或代码错误）"
    return 1
  fi

  # 腾讯接口字段: $2名称 $3代码 $4现价 $5昨收 $6今开 $7成交量(手)
  # $31日期时间 $33涨跌% $34最高 $35最低 $38成交额(万) $39换手率 $40市盈率 $44振幅 $47市净率
  local ymd name row
  ymd=$(awk -F'~' '{print substr($31,1,8)}' <<< "$raw")
  name=$(awk -F'~' '{print $2}' <<< "$raw")
  row=$(awk -F'~' '{
    printf "%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n",
      substr($31,1,8), $2, $3, $6, $34, $35, $4, $5, $33, $7, $38, $39, $40, $47, $44
  }' <<< "$raw")

  # 同一天重复运行时更新该行（收盘后再跑可拿到收盘价）
  if [[ -f "$csv" ]] && grep -q "^${ymd}," "$csv"; then
    sed -i "s/^${ymd},.*/${row}/" "$csv"
    echo "  [UPD]  ${row}"
    return 0
  fi

  if [[ ! -f "$csv" ]]; then
    echo "date,name,code,open,high,low,close,prev_close,change_pct,volume_hand,amount_wan,turnover_pct,pe,pb,amplitude_pct" > "$csv"
  fi
  echo "$row" >> "$csv"
  echo "  [OK]   ${row}"
}

echo "股票数据记录 $(date '+%Y-%m-%d %H:%M:%S')"
for s in "${STOCKS[@]}"; do
  record "$s"
done
