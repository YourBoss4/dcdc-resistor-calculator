# 电阻拆解 Finder 修复 HANDOFF
日期：2026-11-18
主战场：`/Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac`

## 任务
用户提供一份旧版 Python Finders（单颗电阻拆解参考），反馈：
1. 只有串联结果，从来不出现并联；
2. 要求算 11.1 和 12.5。
旧代码核心在 `find_res()` / `calc_res_values()`，全局数组
`arrayinput = [5, 6, 15, 22, 25, 41.25, 75]`，另有 array24 / array96。
用户随后明确指出：`DCDC2_Designer_calculator_V4_mobile.html` 里的代码
才是「更新、更完整、更准确」的版本，应以它为准。

## 【重要更正】权威真源 = V4 HTML，不是自造口径
第一版修复曾用【绝对容差 abs(value-res) <= tol】自造口径，方向错了。
已纠正：`tools/res_finder_fixed.py` 现直接委托
`core.dcdc_core.disassemble_resistor()`，该函数是
`DCDC2_Designer_calculator_V4_mobile.html:896 disassembleResistorCalc()`
的逐函数 Python 移植（Web/小程序/Flutter/Python 四端一致）。
**以后凡涉及拆解算法，一律以 V4 HTML / core 为准，不要另写简化算法。**

V4 口径要点（与旧 Python Finders 的差异）：
- 误差是【相对精度 precision】（0.01=±1%，0=精确），不是绝对 tol
- 支持单颗 / 串联 / 并联，并列全部方案
- 并联有 maxRatio=200 上限，且仅 `<=1000` 的子集参与并联
- 所有阻值 `toFixed(3)` 对齐后再比较；结果按相对误差升序

## 旧版 bug 根因（供对照，不必再修）
1. `round(arrayPSA[m])` 后比较：`round(12.5)==12`（银行家舍入），吞掉 12.5 并联解。
2. `- [ ]` 任务列表前缀混进代码成为注释，`types` 从未初始化，
   "并联"字样永远拼不进输出——字面现象的直接原因。
3. `break` 只取首个匹配 + 浮点 `==` 查中间表，漏解。

## 修复产物
- `tools/res_finder_fixed.py`：V4 权威口径的拆解入口（委托 core），
  可直接 `python3 tools/res_finder_fixed.py` 运行，或 import find_res 调用。
  支持 e6/e12/e24/e96 勾选、custom 自定义库、precision 相对精度。

## 验证结果（已用 core 与 V4 对齐，arrayinput = [5,6,15,22,25,41.25,75]）
纯自定义库：
- `12.5 / precision=0` → 2 组并联：15‖75=12.5、25‖25=12.5（误差 0）
- `11.1 / precision=0` → 无解
- `11.1 / precision=0.01(1%)` → 3 组：串联 5+6=11、并联 15‖41.25=11、并联 22‖22=11（均 0.9009%）
叠加 E24：
- `12.5 / 0` → 5 组（3 串 + 2 并），全误差 0
- `11.1 / 0` → 5 组串联全误差 0（1.1+10、2+9.1、3.6+7.5、4.3+6.8、5.1+6）

## 下次接手注意
- 拆解/分压算法的唯一真源：Web=`DCDC2_Designer_calculator_V4_mobile.html`，
  Python=`core/dcdc_core.py`，小程序=`miniprogram/utils/calc.js`，Flutter=`flutter_app/lib/logic/dcdc_calc.dart`。改一处必须四端同步 + 跑 `tests/compare.py`。
- `round(x)` 的银行家舍入会让 .5 值跳变，禁止「先 round 再比较」。
- 用户从 Markdown 贴代码时，`- [ ]` 前缀会混进代码成注释，先检查行首。
- 拆解精度用相对 precision，不是绝对 tol；tol=0 语义靠 precision=0 表达。
