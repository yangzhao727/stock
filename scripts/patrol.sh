#!/usr/bin/env bash
# patrol.sh — 自动巡查：全池行情 + 触发位核对（防守信号 + 开火信号）
# 输出1：TRIGGER/WARN/INFO 行（供 Claude 对话读取）
# 输出2：写入 patrol_status.js（供 dashboard.html / GitHub 公开页展示）
# 末尾自动推送 patrol_status.js 到 GitHub Pages
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="$SCRIPT_DIR/../patrol_status.js"

codes="sz002403,sz002029,sz002261,sz002969,sz002242,sz002297,sz002241,sh600936,sh603660,sz000995,sh603319,sz300006,sh601138,sz000063,sz002156,sz002230,sz002415,sz000938,sh601100,sz002472,sz000034,sh600498,sh603496,sz000158"
data=$(curl -s --max-time 15 "https://qt.gtimg.cn/q=$codes&r=$RANDOM$(date +%H%M%S)" | iconv -f GBK -t UTF-8//IGNORE)

raw=$(echo "$data" | tr ';' '\n' | grep '^v_' | sed 's/^v_[a-z]*="//' | awk -F'~' '
{
  nm=$2; sym=$3; p=$4+0
  # —— 歌尔：11-27 已 23.04 全清（+5,982）；12-03 企稳D1，重启三条件制 ——
  if (sym=="002241") {
    if (p<=22.00)      printf "WARN|歌尔股份|跌破22.00：企稳失败\n"
    else if (p>=22.13 && p<=22.30) printf "INFO|歌尔股份|收复22.13：重启条件+1（需企稳2天+资金连续）\n"
    else if (p>=23.00 && p<=23.20) printf "TRIGGER接回|歌尔股份|重启后回踩23.0~23.2：缩量守住→接回评估1万（止损22.0）\n"
    else if (p>=24.40) printf "INFO|歌尔股份|到前平台24.4：观察\n"
  }
  # —— 观察池（📝预案亮灯≠开火令；换仓需 A 级门槛+用户确认）——
  else if (sym=="002242") {
    if (p<=33.30)      printf "WARN|九阳股份|跌破下一跌停位33.30：瓦解加速\n"
    else if (p<=40.00) printf "WARN|九阳股份|瓦解进行中（12-03跌停36.99）：反弹=逃命波，禁接\n"
    else if (p>=42.20) printf "INFO|九阳股份|收复12-02位41.10上方：定心丸观察\n"
  }
  else if (sym=="002403") {
    if (p<=10.00)       printf "WARN|爱仕达|跌破10.00：二连板结构坏\n"
    else if (p>=10.40 && p<=10.50) printf "TRIGGER接回|爱仕达|回踩区10.4~10.5：缩量守住→5千试仓（止损10.0）\n"
  }
  else if (sym=="002969") {
    if (p<=8.29)       printf "WARN|嘉美包装|跌破12-01低点8.29：继续冷冻\n"
    else if (p>=8.90)  printf "INFO|嘉美包装|缩量过8.90：反抽确认\n"
  }
  else if (sym=="002297") {
    if (p<=12.77)      printf "WARN|博云新材|跌破12-01低点12.77：反弹夭折\n"
    else if (p>=13.55) printf "INFO|博云新材|缩量站稳13.55：解冻观察\n"
  }
  else if (sym=="600936") {
    if (p<=3.53)       printf "WARN|北投科技|跌破冷冻线3.53：继续冷冻\n"
    else if (p>=3.70)  printf "INFO|北投科技|放量过3.70：解冻观察\n"
  }
  else if (sym=="000995") {
    if (p<=14.46)      printf "WARN|皇台酒业|跌破12-01低点14.46：继续看戏\n"
  }
  else if (sym=="603319") {
    if (p<=18.65)      printf "WARN|美湖股份|跌破冷冻线18.65：反弹夭折\n"
    else if (p>=20.00) printf "INFO|美湖股份|放量过20.00：解禁确认\n"
  }
  else if (sym=="002261") {
    if (p<=28.50)       printf "WARN|拓维信息|冷却线28.50跌破：远离\n"
    else if (p>=33.77)  printf "INFO|拓维信息|过三连板位33.77：情绪重启→纯观察\n"
  }
  else if (sym=="601138") {
    if (p<=41.20)       printf "WARN|工业富联|止损线41.2跌破：放弃观察\n"
    else if (p>=43.00 && p<=43.50) printf "TRIGGER接回|工业富联|入场区43.0~43.5：缩量守住→评估接回≤1万\n"
    else if (p>=46.50)  printf "INFO|工业富联|过20日高46.5：看49\n"
  }
  else if (sym=="000063") {
    if (p<=26.20)       printf "WARN|中兴通讯|止损线26.2跌破：放弃观察\n"
    else if (p>=26.90 && p<=27.20) printf "TRIGGER接回|中兴通讯|入场区26.9~27.2：缩量守住→评估接回≤1万\n"
    else if (p>=29.10)  printf "INFO|中兴通讯|过20日高29.1：看30.5\n"
  }
  else if (sym=="002156") {
    if (p<=41.00)       printf "WARN|通富微电|止损线41.0跌破：放弃观察\n"
    else if (p>=42.50 && p<=43.00) printf "TRIGGER接回|通富微电|入场区42.5~43.0：缩量守住→评估接回≤1万\n"
    else if (p>=50.00)  printf "INFO|通富微电|过20日高50：放量则续持\n"
  }
  else if (sym=="002230") {
    if (p<=33.70)       printf "WARN|科大讯飞|止损线33.7跌破：放弃观察\n"
    else if (p>=35.00 && p<=35.50) printf "TRIGGER接回|科大讯飞|入场区35.0~35.5：缩量守住→评估接回≤1万\n"
    else if (p>=39.50)  printf "INFO|科大讯飞|过20日高39.5：放量则续持\n"
  }
  else if (sym=="002415") {
    if (p<=32.40)       printf "WARN|海康威视|止损线32.4跌破：放弃观察\n"
    else if (p>=33.00 && p<=33.30) printf "TRIGGER接回|海康威视|入场区33.0~33.3：缩量守住→评估接回≤1万\n"
    else if (p>=35.80)  printf "INFO|海康威视|过20日高35.8：看37\n"
  }
  else if (sym=="300006") {
    if (p<=8.21)       printf "WARN|莱美药业|破12-03低点8.21：疑有新利空，禁碰\n"
    else if (p>=9.20)  printf "INFO|莱美药业|收复9.20：降级观察（利空仍未查明）\n"
  }
  # —— 12-03 新增冷却观察（华为算力/机器人轮动备选；Fed周12-10前冻结）——
  else if (sym=="000938") {
    if (p<=22.50)      printf "WARN|紫光股份|跌破22.50：冷却作废\n"
    else if (p>=24.00 && p<=24.50) printf "INFO|紫光股份|回踩区24.0~24.5：缩量守住→复核（Fed周冻结）\n"
  }
  else if (sym=="601100") {
    if (p<=87.00)      printf "WARN|恒立液压|跌破87：冷却作废\n"
    else if (p>=90.00 && p<=92.00) printf "INFO|恒立液压|回踩区90~92：缩量守住→复核（Fed周冻结）\n"
  }
  else if (sym=="002472") {
    if (p<=36.00)      printf "WARN|双环传动|跌破36：冷却作废\n"
    else if (p>=38.00 && p<=38.50) printf "INFO|双环传动|回踩区38~38.5：缩量守住→复核（Fed周冻结）\n"
  }
  # —— 昇腾回调作战名单（12-04 建；Fed周12-10前冻结；四条件复核后才开火）——
  else if (sym=="000034") {
    if (p<=24.50)      printf "WARN|神州数码|跌破24.50：炸板出货确认，移出名单\n"
    else if (p>=25.50 && p<=26.50) printf "INFO|神州数码|回踩区25.5~26.5：缩量守住+资金转正→复核\n"
  }
  else if (sym=="600498") {
    if (p<=25.50)      printf "WARN|烽火通信|跌破25.50：移出名单\n"
    else if (p>=27.30 && p<=28.00) printf "INFO|烽火通信|回踩区27.3~28.0：缩量守住→复核\n"
  }
  else if (sym=="603496") {
    if (p<=18.80)      printf "WARN|恒为科技|跌破18.80：移出名单\n"
    else if (p>=20.40 && p<=20.80) printf "INFO|恒为科技|回踩区20.4~20.8：缩量守住→复核\n"
  }
  else if (sym=="000158") {
    if (p<=17.90)      printf "WARN|常山北明|跌破17.90：妖灭线→板块情绪警报\n"
    else if (p>=19.00 && p<=20.00) printf "INFO|常山北明|开板回踩19~20：观察（娱乐仓铁律未批准不执行）\n"
  }
  # —— 三花智控（机器人执行器，PRIO③）——
  else if (sym=="002050") {
    if (p<=33.20)      printf "WARN|三花智控|止损线33.20跌破：放弃观察\n"
    else if (p>=34.50 && p<=35.00) printf "TRIGGER接回|三花智控|入场区34.5~35.0：缩量守住+资金转绿→评估≤1万\n"
  }
  # —— 苏州科达（冷冻）——
  else if (sym=="603660") {
    if (p<=8.15)       printf "WARN|苏州科达|跌破8.15：继续冷冻\n"
  }
}')

# —— 主力资金大幅净流入监控（12-01 用户规则：流入大必须重点提醒）——
# 阈值: 单票主力净流入 ≥5000万 或 净占比 ≥+3% → 亮"资金"灯
# 东财接口间歇性失联：三节点轮询容错
secids=$(echo "$codes" | sed 's/sz/0./g; s/sh/1./g')
flows=""
for h in push2.eastmoney.com 82.push2.eastmoney.com push2delay.eastmoney.com; do
  flows=$(curl -s --max-time 10 -H "User-Agent: Mozilla/5.0" "https://$h/api/qt/ulist.np/get?fltt=2&secids=$secids&fields=f12,f14,f62,f184" | sed 's/.*"diff":\[//; s/\].*//; s/},{/}\n{/g; s/[{}"]//g')
  [ -n "$flows" ] && break
done
funds=$(echo "$flows" | awk -F',' '{
  name=""; f62=0; f184=0
  for(i=1;i<=NF;i++){split($i,b,":")
    if(b[1]=="f14")name=b[2]; else if(b[1]=="f62")f62=b[2]+0; else if(b[1]=="f184")f184=b[2]+0}
  if(f62>=50000000 || f184>=3) printf "TRIGGER资金|%s|主力净流入%.0f万（占比%.1f%%）：大资金进场\n", name, f62/10000, f184
}')

now=$(date '+%Y-%m-%d %H:%M:%S')

# —— 开火优先级（每日盘前/收盘由 Claude 更新此配置，供看板巡查面板展示）——
# 格式: 序号|名称|入场条件|仓位|止损 —— 用 \n 分隔条目
PRIO='①爱仕达|10.4~10.5缩量守住（合同顺延）|5千|止损10.0
②歌尔|重启观察：企稳2天+资金连续+收复22.13|先不动|-
③三花智控|34.5~35.0缩量守住（资金转绿才有效）|1万|止损33.2
🚦大盘闸|上证3620~3640不破|破3590全取消|Fed周12-10前单笔≤1万'

if [ -n "$raw" ]; then
  raw="$raw
$funds"
  alerts=$(echo "$raw" | awk -F'|' '{
    gsub(/"/,"",$2); gsub(/"/,"",$3); gsub(/"/,"",$4)
    printf "{\"level\":\"%s\",\"name\":\"%s\",\"msg\":\"%s\"},", $1, $2, $3
  }')
  prio=$(echo "$PRIO" | awk -F'|' '{
    gsub(/"/,"",$1); gsub(/"/,"",$2); gsub(/"/,"",$3); gsub(/"/,"",$4)
    printf "{\"rank\":\"%s\",\"cond\":\"%s\",\"size\":\"%s\",\"stop\":\"%s\"},", $1, $2, $3, $4
  }')
  printf 'window.PATROL = { time: "%s", alerts: [%s], priority: [%s] };\n' "$now" "$alerts" "$prio" > "$OUT"
  echo "$raw"
else
  raw="$funds"
  prio=$(echo "$PRIO" | awk -F'|' '{
    gsub(/"/,"",$1); gsub(/"/,"",$2); gsub(/"/,"",$3); gsub(/"/,"",$4)
    printf "{\"rank\":\"%s\",\"cond\":\"%s\",\"size\":\"%s\",\"stop\":\"%s\"},", $1, $2, $3, $4
  }')
  printf 'window.PATROL = { time: "%s", alerts: [%s], priority: [%s] };\n' "$now" "$(echo "$raw" | awk -F'|' 'NF>1{gsub(/"/,"",$2); gsub(/"/,"",$3); gsub(/"/,"",$4); printf "{\"level\":\"%s\",\"name\":\"%s\",\"msg\":\"%s\"},", $1, $2, $3}')" "$prio" > "$OUT"
  echo "OK $now 无触发"
fi

# 自动推送到 GitHub Pages（公开网页巡查面板实时更新）
cd "$SCRIPT_DIR/.."
if git rev-parse --git-dir >/dev/null 2>&1; then
  git add -f patrol_status.js 2>/dev/null || true
  if ! git diff --cached --quiet patrol_status.js 2>/dev/null; then
    git commit -m "patrol $(date +%H:%M)" >/dev/null 2>&1 || true
    git push origin main >/dev/null 2>&1 || true
  fi
fi
