/// DCDC 电阻设计器 · 桌面端页面
/// 深色精密仪器风：左参数面板 / 右电路图 + 白话配方 + 联动结果列表。
/// 专为新手设计：零说明书上手、所见即所得、真一键复制、点击联动。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/dcdc_core.dart';
import '../logic/inventory.dart';
import '../theme.dart';
import '../widgets/radio_panel.dart';
import '../widgets/circuit_diagram.dart';
import '../widgets/vintage_radio_tuner.dart';

class DcdcPage extends StatefulWidget {
  const DcdcPage({super.key});

  @override
  State<DcdcPage> createState() => _DcdcPageState();
}

class _DcdcPageState extends State<DcdcPage> {
  // ── 参数输入 ──
  final _voutCtrl = TextEditingController(text: '3.3');
  final _vfbCtrl = TextEditingController(text: '0.8');
  final _tolCtrl = TextEditingController(text: '3');
  final _customE6Ctrl = TextEditingController();

  // ── 常用固定 RB 快捷选择（null 代表全自动推荐） ──
  double? _fixedRb;

  // ── 展开高级配置 ──
  bool _showAdvanced = false;
  String _rbMode = rbModeCommon;
  String _inventoryName = 'R50W_E24_plus';

  // ── 结果与当前选中项 ──
  List<DcdcResult> _results = [];
  int _selectedIndex = 0;
  String? _validationWarning;

  final numberInput = [
    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
  ];

  @override
  void initState() {
    super.initState();
    // 首次进入即用默认参数计算，开箱即见结果与电路图
    WidgetsBinding.instance.addPostFrameCallback((_) => _calculate());
  }

  @override
  void dispose() {
    _voutCtrl.dispose();
    _vfbCtrl.dispose();
    _tolCtrl.dispose();
    _customE6Ctrl.dispose();
    super.dispose();
  }

  /// 与电路图一致的紧凑阻值格式化。
  static String _fmt(double v) {
    final s = v.abs() >= 100
        ? v.toStringAsFixed(1)
        : (v.abs() >= 10 ? v.toStringAsFixed(2) : v.toStringAsFixed(3));
    return s.contains('.') ? s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '') : s;
  }

  /// 计算分压网络静态电流：Idiv = Vout / (RT + RB)
  static String _calcCurrent(double vout, double rt, double rb) {
    final rTotalK = rt + rb;
    if (rTotalK <= 0) return '--';
    final uA = (vout / rTotalK) * 1000;
    if (uA >= 1000) {
      return '${(uA / 1000).toStringAsFixed(2)} mA';
    }
    return '${uA.toStringAsFixed(1)} μA';
  }

  /// 回路电流数值（μA），用于结果表排序
  static double _currentUa(double vout, double rt, double rb) {
    final rTotalK = rt + rb;
    return rTotalK <= 0 ? double.nan : (vout / rTotalK) * 1000;
  }

  void _snack(String msg, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: isSuccess ? const Color(0xFF1E3A28) : null,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  void _calculate() {
    final vout = double.tryParse(_voutCtrl.text.trim());
    final vfb = double.tryParse(_vfbCtrl.text.trim());

    setState(() {
      _validationWarning = null;
    });

    if (vout == null || vfb == null || vout <= 0 || vfb <= 0) {
      setState(() {
        _validationWarning = '请输入有效的电压数值（Vout 与 VFB 均需大于 0）';
      });
      return;
    }
    if (vfb >= vout) {
      setState(() {
        _validationWarning = '降压特性要求：输出电压 Vout (${vout}V) 必须大于芯片基准 VFB (${vfb}V)';
      });
      return;
    }
    final tol = double.tryParse(_tolCtrl.text.trim()) ?? 3;
    if (tol < 0 || !tol.isFinite) {
      setState(() {
        _validationWarning = '容差必须为非负数字';
      });
      return;
    }

    final customE6 = parseCustomResistors(_customE6Ctrl.text);
    final inventory =
        _rbMode == rbModeInventory ? INVENTORIES[_inventoryName] : null;

    try {
      var results = calculateDcdcResistors(
        vout: vout,
        vfb: vfb,
        tolerance: tol,
        customE6: customE6.isEmpty ? null : customE6,
        customRb: _fixedRb != null ? [_fixedRb!] : null,
        rbMode: _rbMode,
        inventory: inventory,
        preferParallel: true, // 刻意设计：并联强优先（免改 PCB）
      );
      // 历史需求：结果 >300 条时封顶，避免全量渲染卡顿（小程序/Python GUI 同口径）
      const maxResults = 300;
      final truncated = results.length > maxResults;
      if (truncated) results = results.sublist(0, maxResults);

      setState(() {
        _results = results;
        _selectedIndex = 0; // 默认选中首选
        if (results.isEmpty) {
          _validationWarning = '当前容差(±$tol%)下未搜寻到合适组合，可尝试放宽容差或取消指定RB';
        } else if (truncated) {
          _validationWarning = '匹配方案超过 $maxResults 组，仅展示排序最前的 $maxResults 组（收紧容差可减少结果）';
        }
      });
    } catch (e) {
      _snack('计算出错：$e');
    }
  }

  /// 点击预设 Vout，自动填入并直接计算
  void _selectPresetVout(double v) {
    _voutCtrl.text = v.toString();
    _calculate();
  }

  /// 点击预设 VFB，自动填入并直接计算
  void _selectPresetVfb(double v) {
    _vfbCtrl.text = v.toString();
    _calculate();
  }

  /// 快捷指定下偏置 RB，自动重新计算
  void _selectFixedRb(double? rb) {
    setState(() => _fixedRb = rb);
    _calculate();
  }

  /// 配方卡：奶黄读数窗（VOUT / RT / RB）+ 误差条 + RT 构成 + 复制按钮。
  /// 收音机面板式展示当前选中方案的关键读数。
  Widget _buildRecipeCard(DcdcResult sel) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: DcdcTheme.panel,
          borderRadius: BorderRadius.circular(DcdcTheme.radius),
          border: Border.all(color: DcdcTheme.accent.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 标题行：指示灯 + 方案号 + 方式徽章
            Row(
              children: [
                const PilotLamp(color: DcdcTheme.signal, size: 9),
                const SizedBox(width: 10),
                Text(
                  '当前选中方案 #${_selectedIndex + 1}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: DcdcTheme.accent,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: sel.method == '单颗' ? DcdcTheme.signalBg : DcdcTheme.warnBg,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    sel.method,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel.method == '单颗' ? DcdcTheme.signal : DcdcTheme.warn,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 奶黄读数窗：三个关键读数像收音机频率窗
            Row(
              children: [
                Expanded(
                  child: DialWindow(
                    label: 'VOUT',
                    value: sel.actualVout.toStringAsFixed(4),
                    unit: 'V',
                    fontSize: 22,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DialWindow(
                    label: 'RT',
                    value: _fmt(sel.rt),
                    unit: 'kΩ',
                    fontSize: 22,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DialWindow(
                    label: 'RB',
                    value: _fmt(sel.rb),
                    unit: 'kΩ',
                    fontSize: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 误差读数：按冷暖语义着色
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: DcdcTheme.errorBg(sel.errorPercent),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                    color: DcdcTheme.errorColor(sel.errorPercent).withValues(alpha: 0.5)),
              ),
              child: Row(children: [
                Text(
                  '误差 ${sel.errorPercent >= 0 ? '+' : ''}${sel.errorPercent.toStringAsFixed(3)}%',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: DcdcTheme.errorColor(sel.errorPercent),
                    fontFamily: 'SF Mono',
                  ),
                ),
                const Spacer(),
                Text(
                  'K = ${(sel.rt / sel.rb).toStringAsFixed(4)}   ·   ${_calcCurrent(sel.actualVout, sel.rt, sel.rb)}',
                  style: const TextStyle(fontSize: 12, color: DcdcTheme.muted),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Text(
              'RT 构成：${sel.resistors.map(_fmt).join(sel.method == '并联' ? ' ‖ ' : ' + ')} ${sel.method}',
              style: const TextStyle(fontSize: 13, color: DcdcTheme.text),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _copyCurrentRecipe,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('复制方案配方'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    textStyle: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  /// 复制当前选中的具体方案配方（真实写入剪贴板）
  void _copyCurrentRecipe() {
    if (_results.isEmpty) {
      _snack('暂无方案可复制');
      return;
    }
    final sel = _results[_selectedIndex.clamp(0, _results.length - 1)];
    final partsStr = sel.resistors.map(_fmt).join(sel.method == '并联' ? ' || ' : ' + ');
    final idiv = _calcCurrent(sel.actualVout, sel.rt, sel.rb);

    final voutVal = double.tryParse(_voutCtrl.text.trim());
    final vfbVal = double.tryParse(_vfbCtrl.text.trim());
    final targetK = (voutVal != null && vfbVal != null && vfbVal > 0 && voutVal > vfbVal)
        ? (voutVal / vfbVal - 1.0)
        : null;

    final text = StringBuffer()
      ..writeln('【DCDC 分压电阻配方】')
      ..writeln('• 目标电压: ${_voutCtrl.text} V (芯片基准 VFB: ${_vfbCtrl.text} V)')
      ..writeln('• 分压比 K (RT/RB): 目标 ${targetK != null ? targetK.toStringAsFixed(4) : '--'} | 实际 ${(sel.rt / sel.rb).toStringAsFixed(4)}')
      ..writeln('• 上偏置 RT: ${_fmt(sel.rt)} kΩ  [${sel.method}: $partsStr kΩ]')
      ..writeln('• 下偏置 RB: ${_fmt(sel.rb)} kΩ  [单颗标准料]')
      ..writeln('• 实际输出: ${sel.actualVout.toStringAsFixed(4)} V')
      ..writeln('• 输出误差: ${sel.errorPercent >= 0 ? '+' : ''}${sel.errorPercent.toStringAsFixed(3)}% (${sel.errorMv.toStringAsFixed(1)} mV)')
      ..writeln('• 分压回路电流: $idiv');

    Clipboard.setData(ClipboardData(text: text.toString()));
    _snack('✓ 已复制当前方案配方，可直接粘贴进原理图或BOM', isSuccess: true);
  }

  /// 批量导出全部计算结果为标准文本（真实写入剪贴板）
  void _exportAll() {
    if (_results.isEmpty) {
      _snack('暂无结果可导出');
      return;
    }
    final lines = _results.asMap().entries.map((e) {
      final i = e.key + 1;
      final r = e.value;
      final parts = r.resistors.map(_fmt).join(r.method == '并联' ? '||' : '+');
      final idiv = _calcCurrent(r.actualVout, r.rt, r.rb);
      return '#$i | Vout=${r.actualVout.toStringAsFixed(4)}V | RT=${_fmt(r.rt)}k ($parts) | RB=${_fmt(r.rb)}k | 误差=${r.errorPercent >= 0 ? '+' : ''}${r.errorPercent.toStringAsFixed(2)}% | 电流=$idiv | ${r.method}';
    }).toList();

    final text = '【DCDC 分压计算结果汇总】\n'
        '输入目标: Vout=${_voutCtrl.text}V, VFB=${_vfbCtrl.text}V, 容差=${_tolCtrl.text}%\n'
        '方案总计: ${_results.length} 组\n'
        '--------------------------------------------------------\n'
        '${lines.join('\n')}';

    Clipboard.setData(ClipboardData(text: text));
    _snack('✓ 已复制全部 ${_results.length} 组结果至剪贴板', isSuccess: true);
  }

  @override
  Widget build(BuildContext context) {
    final selectedResult = _results.isEmpty
        ? null
        : _results[_selectedIndex.clamp(0, _results.length - 1)];

    final vfbValue = selectedResult == null
        ? null
        : double.tryParse(_vfbCtrl.text.trim());

    return Scaffold(
      backgroundColor: DcdcTheme.canvas,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ───── 左侧：参数面板（极简新手引导） ─────
            SizedBox(
              width: 360,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _PurposeNote(
                      Icons.tune,
                      '输入 Vout 与 VFB，自动求解 RT/RB 分压组合',
                    ),
                    const SizedBox(height: 12),

                    // 1. 核心目标参数
                    CardBox(
                      title: '核心目标参数',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Vout 输入
                          TextField(
                            controller: _voutCtrl,
                            inputFormatters: numberInput,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: DcdcTheme.valueStyle,
                            decoration: const InputDecoration(
                              labelText: '目标输出电压 Vout (V)',
                              hintText: '例：3.3 或 5.0',
                            ),
                            onSubmitted: (_) => _calculate(),
                          ),
                          const SizedBox(height: 8),
                          // Vout 快捷胶囊行
                          _voutPresets(),
                          const SizedBox(height: 14),

                          // VFB 输入
                          TextField(
                            controller: _vfbCtrl,
                            inputFormatters: numberInput,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: DcdcTheme.valueStyle,
                            decoration: const InputDecoration(
                              labelText: '芯片反馈基准 VFB (V)',
                              hintText: '查芯片手册，常见 0.8 或 0.6',
                            ),
                            onSubmitted: (_) => _calculate(),
                          ),
                          const SizedBox(height: 8),
                          // VFB 快捷胶囊行
                          _vfbPresets(),
                          const SizedBox(height: 14),

                          // 指定 RB（复古收音机调谐波段滑块）
                          VintageRadioTuner(
                            selectedRb: _fixedRb,
                            onRbChanged: _selectFixedRb,
                            isLowK: (() {
                              final vo = double.tryParse(_voutCtrl.text.trim());
                              final vf = double.tryParse(_vfbCtrl.text.trim());
                              return vo != null && vf != null && vf > 0 && vo > vf && (vo / vf - 1.0) < 1.0;
                            })(),
                          ),
                          const SizedBox(height: 14),

                          // 容差输入与快捷
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _tolCtrl,
                                  inputFormatters: numberInput,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  style: DcdcTheme.valueStyle,
                                  decoration: const InputDecoration(
                                    labelText: '容差 (%)',
                                  ),
                                  onSubmitted: (_) => _calculate(),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _tolChip('0.5%'),
                              const SizedBox(width: 4),
                              _tolChip('1%'),
                              const SizedBox(width: 4),
                              _tolChip('3%'),
                            ],
                          ),

                          // 实时工程推导卡：K 比例与 RT 构成
                          _kDerivationCard(),

                          if (_validationWarning != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: DcdcTheme.warnBg,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: DcdcTheme.warn.withValues(alpha: 0.5)),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.info_outline, size: 16, color: DcdcTheme.warn),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _validationWarning!,
                                      style: const TextStyle(fontSize: 11, color: DcdcTheme.warn, height: 1.3),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 开始计算大按钮
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _calculate,
                        icon: const Icon(Icons.calculate_outlined, size: 18),
                        label: const Text('开始计算'),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 高级物料与库存配置（自定义折叠，避免ListTile嵌套断言）
                    CardBox(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            onTap: () => setState(() => _showAdvanced = !_showAdvanced),
                            borderRadius: BorderRadius.circular(6),
                            child: Row(
                              children: [
                                const Text(
                                  '高级物料与库存配置',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: DcdcTheme.muted,
                                  ),
                                ),
                                const Spacer(),
                                Icon(
                                  _showAdvanced
                                      ? Icons.keyboard_arrow_up
                                      : Icons.keyboard_arrow_down,
                                  size: 18,
                                  color: DcdcTheme.muted,
                                ),
                              ],
                            ),
                          ),
                          if (_showAdvanced) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: _customE6Ctrl,
                              style: DcdcTheme.valueStyle,
                              decoration: const InputDecoration(
                                labelText: '补充私有阻值 (kΩ, 逗号分隔)',
                                hintText: '例：33, 47, 68',
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text('RB 搜索模式', style: DcdcTheme.labelStyle),
                            const SizedBox(height: 6),
                            SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(value: rbModeCommon, label: Text('常用5值')),
                                ButtonSegment(value: rbModeExtended, label: Text('扩展')),
                                ButtonSegment(value: rbModeInventory, label: Text('库存物料')),
                              ],
                              selected: {_rbMode},
                              onSelectionChanged: (selected) {
                                if (selected.isNotEmpty) {
                                  setState(() => _rbMode = selected.first);
                                  _calculate();
                                }
                              },
                            ),
                            if (_rbMode == rbModeInventory) ...[
                              const SizedBox(height: 10),
                              DropdownButton<String>(
                                value: _inventoryName,
                                isExpanded: true,
                                items: INVENTORIES.keys
                                    .map((k) => DropdownMenuItem<String>(
                                          value: k,
                                          child: Text(k, style: DcdcTheme.valueStyle),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _inventoryName = v);
                                    _calculate();
                                  }
                                },
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ───── 右侧：电路图 + 白话配方 + 联动结果表格 ─────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 顶部：电路图（固定 400×250 等比）+ 配方卡左右并排，
                  // 竖向只占 ~280，把空间留给下方结果表（原竖排时表格被挤到几乎不可见）
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                    child: LayoutBuilder(builder: (context, c) {
                      // 窄面板（测试视口 / 小窗）时示意图与配方卡上下堆叠，避免溢出
                      final stacked = c.maxWidth < 900;
                      final diagram = Padding(
                        padding: EdgeInsets.only(right: stacked ? 0 : 16),
                        child: CircuitDiagram(
                          rt: selectedResult?.rt,
                          rb: selectedResult?.rb,
                          vout: selectedResult?.actualVout,
                          vfb: vfbValue,
                          method: selectedResult?.method,
                          rtParts: selectedResult?.resistors,
                          rtMethod: selectedResult?.method,
                        ),
                      );
                      final recipe = selectedResult == null ? null : _buildRecipeCard(selectedResult);
                      if (stacked) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(alignment: Alignment.centerLeft, child: diagram),
                            if (recipe != null) ...[const SizedBox(height: 12), recipe],
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          diagram,
                          if (recipe != null) Expanded(child: recipe),
                        ],
                      );
                    }),
                  ),
                  // 结果统计与批量导出栏
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                    child: Row(
                      children: [
                        Text(
                          '计算结果 ${_results.length} 组  (点击任意一行可在上方切换电路图与配方)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: DcdcTheme.muted,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const Spacer(),
                        OutlinedButton.icon(
                          onPressed: _exportAll,
                          icon: const Icon(Icons.ios_share_outlined, size: 15),
                          label: const Text('导出全部结果'),
                        ),
                      ],
                    ),
                  ),

                  // 结果表格（支持点击高亮联动）
                  Expanded(
                    child: _results.isEmpty
                        ? const Center(
                            child: Text(
                              '暂无匹配方案，可调整目标电压或放宽容差',
                              style: TextStyle(color: DcdcTheme.muted),
                            ),
                          )
                        : ResultTable(
                            headers: const [
                              '#', 'RT (kΩ)', 'RB (kΩ)', '实际Vout (V)',
                              '误差 (mV)', '误差 (%)', '回路电流', '方式', '用料'
                            ],
                            selectedIndex: _selectedIndex,
                            onRowSelected: (idx) {
                              setState(() => _selectedIndex = idx);
                            },
                            rows: [
                              for (int i = 0; i < _results.length; i++)
                                () {
                                  final r = _results[i];
                                  final idiv = _calcCurrent(r.actualVout, r.rt, r.rb);
                                  return [
                                    '${i + 1}',
                                    _fmt(r.rt),
                                    _fmt(r.rb),
                                    r.actualVout.toStringAsFixed(4),
                                    r.errorMv.toStringAsFixed(1),
                                    '${r.errorPercent >= 0 ? '+' : ''}'
                                        '${r.errorPercent.toStringAsFixed(3)}%',
                                    idiv,
                                    r.method,
                                    r.resistors.map(_fmt).join(
                                        r.method == '并联' ? '||' : '+'),
                                  ];
                                }(),
                            ],
                            errorColumn: 5,
                            sortKeys: [
                              for (final r in _results)
                                [
                                  null, // # 列点击恢复原始顺序
                                  r.rt,
                                  r.rb,
                                  r.actualVout,
                                  r.errorMv,
                                  r.errorPercent,
                                  _currentUa(r.actualVout, r.rt, r.rb),
                                  null, // 方式（字符串列不排）
                                  null, // 用料（字符串列不排）
                                ],
                            ],
                            rowErrorKinds: [
                              for (final r in _results)
                                r.errorMv.abs() < 1e-3
                                    ? 'zero'
                                    : (r.errorMv > 0 ? 'pos' : 'neg'),
                            ],
                            rowErrorPercents: [
                              for (final r in _results) r.errorPercent,
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Vout 常用电压胶囊（带小白场景说明）
  Widget _voutPresets() {
    final presets = [
      (3.3, '3.3V (常用)'),
      (5.0, '5.0V (USB)'),
      (1.8, '1.8V (低功耗)'),
      (1.2, '1.2V (内核)'),
      (1.0, '1.0V'),
      (0.9, '0.9V'),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: presets.map((p) {
        final isSelected = double.tryParse(_voutCtrl.text.trim()) == p.$1;
        return InkWell(
          onTap: () => _selectPresetVout(p.$1),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isSelected ? DcdcTheme.accentDim : DcdcTheme.panel,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isSelected ? DcdcTheme.accent : DcdcTheme.border,
              ),
            ),
            child: Text(
              p.$2,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: isSelected ? DcdcTheme.accent : DcdcTheme.text,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// VFB 真实芯片基准胶囊（带原厂代表芯片标注）
  Widget _vfbPresets() {
    final presets = [
      (0.6, '0.6V (主流MPS/TI)'),
      (0.8, '0.8V (经典通用)'),
      (0.808, '0.808V (MP1584)'),
      (1.23, '1.23V (LM2596)'),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: presets.map((p) {
        final isSelected = double.tryParse(_vfbCtrl.text.trim()) == p.$1;
        return InkWell(
          onTap: () => _selectPresetVfb(p.$1),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isSelected ? DcdcTheme.accentDim : DcdcTheme.panel,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isSelected ? DcdcTheme.accent : DcdcTheme.border,
              ),
            ),
            child: Text(
              p.$2,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: isSelected ? DcdcTheme.accent : DcdcTheme.text,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// 容差快速胶囊
  Widget _tolChip(String tolStr) {
    final val = double.tryParse(tolStr.replaceAll('%', ''));
    final isSelected = _tolCtrl.text.trim() == tolStr.replaceAll('%', '');
    return InkWell(
      onTap: () {
        if (val != null) {
          _tolCtrl.text = tolStr.replaceAll('%', '');
          _calculate();
        }
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? DcdcTheme.accentDim : DcdcTheme.panel,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isSelected ? DcdcTheme.accent : DcdcTheme.border),
        ),
        child: Text(
          tolStr,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
            color: isSelected ? DcdcTheme.accent : DcdcTheme.text,
          ),
        ),
      ),
    );
  }

  /// 实时推导卡：K 比例与 RT 构成分析（Vout = VFB*(1+K)，K = RT/RB = Vout/VFB - 1）
  Widget _kDerivationCard() {
    final vout = double.tryParse(_voutCtrl.text.trim());
    final vfb = double.tryParse(_vfbCtrl.text.trim());
    if (vout == null || vfb == null || vout <= 0 || vfb <= 0 || vfb >= vout) {
      return const SizedBox.shrink();
    }
    final k = vout / vfb - 1.0;
    final fixedRb = _fixedRb;
    final targetRt = fixedRb != null ? k * fixedRb : null;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: DcdcTheme.canvas,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: DcdcTheme.accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flash_on_rounded, size: 14, color: DcdcTheme.accent),
              const SizedBox(width: 4),
              Text(
                '工程推导：目标比例 K = ${_fmt(k)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: DcdcTheme.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            fixedRb != null
                ? '已固定常见 RB = ${_fmt(fixedRb)} kΩ  →  目标 RT = ${_fmt(targetRt!)} kΩ\n正在标准系列/用户序列中求解 RT 的【单颗 / 并联 / 串联】构成'
                : '公式：Vout = VFB × (1 + K)。建议点选上方常用 RB（如 10k/22k），即可聚焦为单目标 RT 构成求解',
            style: const TextStyle(
              fontSize: 11,
              color: DcdcTheme.muted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

/// 页首一句话用途说明
class _PurposeNote extends StatelessWidget {
  final IconData icon;
  final String text;
  const _PurposeNote(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: DcdcTheme.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: DcdcTheme.muted,
              ),
            ),
          ),
        ],
      );
}
