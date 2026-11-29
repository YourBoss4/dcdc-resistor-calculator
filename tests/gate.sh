#!/bin/bash
# DCDC 确定性测试门禁（一键跑全部门禁，任一步失败即退出非零）
# 用法：bash tests/gate.sh [--flutter]
# 门禁：1 Python 单测 2 跨端对拍(主路径) 3 四级对拍(K高级等) 4 Flutter 测试(可选)
set -euo pipefail
cd "$(dirname "$0")/.."

echo "════════ 门禁 1/4：Python 单测 ════════"
python3 -m unittest discover -s tests 2>&1 | tail -3

echo "════════ 门禁 2/4：跨端对拍（DCDC+拆解主路径） ════════"
python3 tests/export_py_results.py >/dev/null 2>&1
node tests/export_js_results.js >/dev/null 2>&1
python3 tests/compare.py

echo "════════ 门禁 3/4：四级对拍（含 K 高级求解） ════════"
python3 tests/compare_v2.py --export-py >/dev/null 2>&1
node tests/export_v2_js.js >/dev/null 2>&1
python3 tests/compare_v2.py 2>&1 | tail -4

if [ "${1:-}" = "--flutter" ]; then
  echo "════════ 门禁 4/4：Flutter 测试 ════════"
  (cd flutter_app && flutter test --no-pub 2>&1 | tail -2)
fi

echo "✅ 全部门禁通过"
