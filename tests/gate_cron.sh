#!/bin/bash
# DCDC 定时门禁执行体：跑 gate.sh（不含慢速 Flutter），结果落盘到 _archive/gate_logs/
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p _archive/gate_logs
TS=$(date +%Y%m%d_%H%M%S)
LOG="_archive/gate_logs/gate_${TS}.log"
bash tests/gate.sh >"$LOG" 2>&1 && echo "[$TS] 门禁通过" || echo "[$TS] 门禁失败（详见 $LOG）"
# 只保留最近 30 份日志
ls -t _archive/gate_logs/gate_*.log 2>/dev/null | tail -n +31 | xargs rm -f 2>/dev/null || true
