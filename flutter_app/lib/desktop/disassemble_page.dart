/// 元器件拆解 · 桌面端页面
/// 深色精密仪器风：左参数面板 / 右等效电路示意 + 白话配方 + 联动结果列表。
/// 专为新手设计：所见即所得、真一键复制、图形化串并联显示、点击联动。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n_x.dart';

import '../logic/dcdc_core.dart' show parseCustomResistors;
import '../logic/disassemble_core.dart';
import '../theme.dart';

class DisassemblePage extends StatefulWidget {
  const DisassemblePage({super.key});

  @override
  State<DisassemblePage> createState() => _DisassemblePageState();
}

class _DisassemblePageState extends State<DisassemblePage> {
  // ── 参数输入 ──
  // 默认 68.75kΩ = 3.3V@0.8V(K=3.125)·RB=22k 的 DCDC 目标 RT，
  // 是黄金解速查表的明星非标值（100‖220 精确还原），开场即演示真实工作流。
  final _targetCtrl = TextEditingController(text: '68.75');
  final _precisionCtrl = TextEditingController(text: '1');
  final _customCtrl = TextEditingController();

  // ── 启用系列（E6 大宗料 + E24 1% 精密料为贴片时代事实标准，默认全开） ──
  bool _e6 = true;
  bool _e12 = false;
  bool _e24 = true;
  bool _e96 = false;

  // ── 排序视角：误差优先 / 成本优先 ──
  bool _costFirst = false;

  // ── 结果与选中项 ──
  List<DisassembleResult> _results = [];
  int _selectedIndex = 0;
  String? _truncatedWarn;

  static const _e6BaseFull = [1.0, 1.5, 2.2, 3.3, 4.7, 6.8];
  static const _e12Base = [1.0, 1.2, 1.5, 1.8, 2.2, 2.7, 3.3, 3.9, 4.7, 5.6, 6.8, 8.2];
  static const _e24Base = [1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0,
                            3.3, 3.6, 3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8, 7.5, 8.2, 9.1];
  static final Set<double> _e6Set = _buildSeries(_e6BaseFull);
  static final Set<double> _e12Set = _buildSeries(_e12Base);
  static final Set<double> _e24Set = _buildSeries(_e24Base);
  static Set<double> _buildSeries(List<double> base) {
    final s = <double>{};
    for (final b in base) {
      for (final m in [0.1, 1.0, 10.0, 100.0, 1000.0]) {
        s.add((b * m * 1e6).round() / 1e6);
      }
    }
    return s;
  }

  static int _costRank(DisassembleResult r) {
    int rank = 0;
    for (final v in r.resistors) {
      final vv = (v * 1e6).round() / 1e6;
      if (_e6Set.contains(vv)) continue;
      if (_e12Set.contains(vv)) { if (rank < 1) rank = 1; continue; }
      if (_e24Set.contains(vv)) { if (rank < 2) rank = 2; continue; }
      rank = 3;
    }
    return rank;
  }

  final numberInput = [
    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _disassemble());
  }

  @override
  void dispose() {
    _targetCtrl.dispose();
    _precisionCtrl.dispose();
    _customCtrl.dispose();
    super.dispose();
  }

  static String _fmt(double v) {
    final s = v.abs() >= 100
        ? v.toStringAsFixed(1)
        : (v.abs() >= 10 ? v.toStringAsFixed(2) : v.toStringAsFixed(3));
    return s.contains('.') ? s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '') : s;
  }

  static String _connectSymbol(String method) => method == '并联' ? ' || ' : ' + ';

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

  void _disassemble() {
    final s = context.l10n;
    final target = double.tryParse(_targetCtrl.text.trim());
    if (target == null || target <= 0 || !target.isFinite) {
      _snack(s.disErrInvalid);
      return;
    }
    final precision = double.tryParse(_precisionCtrl.text.trim());
    if (precision == null || precision < 0 || !precision.isFinite) {
      _snack(s.disErrPrec);
      return;
    }

    final custom = parseCustomResistors(_customCtrl.text);

    try {
      final results = disassembleResistor(
        target,
        precision / 100,
        e6: _e6,
        e12: _e12,
        e24: _e24,
        e96: _e96,
        custom: custom.isEmpty ? null : custom,
      );
      if (_costFirst) {
        final topo = {'单个电阻': 0, '并联': 1, '串联': 2};
        results.sort((a, b) {
          final c = _costRank(a).compareTo(_costRank(b));
          if (c != 0) return c;
          final n = a.resistors.length.compareTo(b.resistors.length);
          if (n != 0) return n;
          final e = a.error.compareTo(b.error);
          if (e != 0) return e;
          return topo[a.method]!.compareTo(topo[b.method]!);
        });
      }
      // 与小程序/Python GUI 同口径：结果 >300 条时封顶，避免全量渲染卡顿
      const maxResults = 300;
      final truncated = results.length > maxResults;
      setState(() {
        _results = truncated ? results.sublist(0, maxResults) : results;
        _selectedIndex = 0;
        _truncatedWarn = truncated ? s.disErrTruncated('$maxResults') : null;
      });
    } catch (e) {
      _snack(s.disErrCalc('$e'));
    }
  }

  void _copyCurrentRecipe() {
    if (_results.isEmpty) return;
    final sel = _results[_selectedIndex.clamp(0, _results.length - 1)];
    final parts = sel.resistors.map((r) => '${_fmt(r)}kΩ').join(_connectSymbol(sel.method));
    final s = context.l10n;
    final method = _methodLabel(s, sel.method);
    final text = '${s.disTmplRecipeTitle}\n'
        '${s.disTmplTarget(_targetCtrl.text)}\n'
        '${s.disTmplMethod(parts, method)}\n'
        '${s.disTmplTotal(_fmt(sel.total))}\n'
        '${s.disTmplErr((sel.error * 100).toStringAsFixed(3))}';
    Clipboard.setData(ClipboardData(text: text));
    _snack(s.disCopiedCurrent, isSuccess: true);
  }

  void _exportAll() {
    if (_results.isEmpty) return;
    final s = context.l10n;
    final lines = _results.asMap().entries.map((e) {
      final i = e.key + 1;
      final r = e.value;
      final parts = r.resistors.map(_fmt).join(_connectSymbol(r.method));
      return s.disRowSummary('${i}', parts, _methodLabel(s, r.method),
          _fmt(r.total), (r.error * 100).toStringAsFixed(3));
    }).toList();
    final text = '${s.disTmplSummaryTitle(_targetCtrl.text, '${_results.length}')}\n'
        '${lines.join('\n')}';
    Clipboard.setData(ClipboardData(text: text));
    _snack(s.disCopiedAll('${_results.length}'), isSuccess: true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final targetValue = double.tryParse(_targetCtrl.text.trim());
    final selectedResult = _results.isEmpty
        ? null
        : _results[_selectedIndex.clamp(0, _results.length - 1)];

    return Scaffold(
      backgroundColor: DcdcTheme.canvas,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ───── 左侧：参数面板 ─────
            SizedBox(
              width: 330,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PurposeNote(
                      Icons.account_tree_outlined,
                      s.disPurpose,
                    ),
                    const SizedBox(height: 12),
                    CardBox(accentColor: DcdcTheme.green,
                      title: s.disCardTitle,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _targetCtrl,
                            inputFormatters: numberInput,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: DcdcTheme.valueStyle,
                            decoration: InputDecoration(
                              labelText: s.disTargetLabel,
                              hintText: s.disTargetHint,
                            ),
                            onSubmitted: (_) => _disassemble(),
                          ),
                          const SizedBox(height: 8),
                          _targetPresets(),
                          const SizedBox(height: 14),

                          TextField(
                            controller: _precisionCtrl,
                            inputFormatters: numberInput,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: DcdcTheme.valueStyle,
                            decoration: InputDecoration(
                              labelText: s.disPrecLabel,
                              hintText: s.disPrecHint,
                            ),
                            onSubmitted: (_) => _disassemble(),
                          ),
                          const SizedBox(height: 8),
                          _precisionButtons(),
                          const SizedBox(height: 14),

                          TextField(
                            controller: _customCtrl,
                            style: DcdcTheme.valueStyle,
                            decoration: InputDecoration(
                              labelText: s.disCustomLabel,
                              hintText: s.disCustomHint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _disassemble,
                        icon: const Icon(Icons.calculate_outlined, size: 18),
                        label: Text(s.disCalcBtn),
                      ),
                    ),
                    const SizedBox(height: 12),
                    CardBox(accentColor: DcdcTheme.green,
                      title: s.disSeriesTitle,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _seriesTile(s.disSeriesE6, _e6, (v) {
                            setState(() => _e6 = v ?? false);
                            _disassemble();
                          }),
                          _seriesTile(s.disSeriesE12, _e12, (v) {
                            setState(() => _e12 = v ?? false);
                            _disassemble();
                          }),
                          _seriesTile(s.disSeriesE24, _e24, (v) {
                            setState(() => _e24 = v ?? false);
                            _disassemble();
                          }),
                          _seriesTile(s.disSeriesE96, _e96, (v) {
                            setState(() => _e96 = v ?? false);
                            _disassemble();
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    CardBox(accentColor: DcdcTheme.green,
                      title: s.disSortTitle,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _radio(s.disSortError, false),
                          _radio(s.disSortCost, true),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ───── 右侧：电路示意 + 白话配方 + 联动结果 ─────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 顶部等效电路图与方案看板
                  _buildVisualEquivalent(targetValue, selectedResult),

                  // 统计与批量导出
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                    child: Row(
                      children: [
Expanded(
                          child: Text(
                            s.disResultCount('${_results.length}'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: DcdcTheme.muted,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const Spacer(),
                        OutlinedButton.icon(
                          onPressed: _exportAll,
                          icon: const Icon(Icons.ios_share_outlined, size: 15),
                          label: Text(s.dcdcExportAllBtn),
                        ),
                      ],
                    ),
                  ),
                  if (_truncatedWarn != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: Text(_truncatedWarn!,
                          style: const TextStyle(fontSize: 11, color: DcdcTheme.warn)),
                    ),

                  // 结果表格
                  Expanded(
                    child: _results.isEmpty
                        ? Center(
                            child: Text(
                              s.disNoMatch,
                              style: const TextStyle(color: DcdcTheme.muted),
                            ),
                          )
                        : ResultTable(
                            headers: s.disHeaders.split('|'),
                            selectedIndex: _selectedIndex,
                            onRowSelected: (i) => setState(() => _selectedIndex = i),
                            rows: [
                              for (int i = 0; i < _results.length; i++)
                                () {
                                  final r = _results[i];
                                  return [
                                    '${i + 1}',
                                    r.resistors.map(_fmt).join(_connectSymbol(r.method)),
                                    _fmt(r.total),
                                    _methodLabel(s, r.method),
                                    (r.error * 100).toStringAsFixed(3),
                                  ];
                                }(),
                            ],
                            errorColumn: 4,
                            sortKeys: [
                              for (final r in _results)
                                [
                                  null,                 // #
                                  null,                 // 推荐用料（字符串）
                                  r.total,              // 等效总阻值
                                  null,                 // 连接方式（字符串）
                                  r.error * 100,        // 误差
                                ],
                            ],
                            rowErrorKinds: [
                              for (final r in _results)
                                r.error < 1e-6 ? 'zero' : 'pos',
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

  /// 算法层 method 字段（中文标识）→ 当前语言显示名
  String _methodLabel(S s, String method) => switch (method) {
        '并联' => s.methodParallel,
        '串联' => s.methodSeries,
        '单个电阻' => s.methodSingleLong,
        _ => method,
      };

  /// 绘制直观的等效串并联电路看板
  Widget _buildVisualEquivalent(double? target, DisassembleResult? sel) {
    final s = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: DcdcTheme.panel,
          borderRadius: BorderRadius.circular(DcdcTheme.radius),
          border: Border.all(color: DcdcTheme.accent.withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 左：目标阻值
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(s.disTargetCol, style: DcdcTheme.labelStyle),
                const SizedBox(height: 4),
                Text(
                  target == null ? '--' : '${_fmt(target)} kΩ',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: DcdcTheme.accent,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 24),
            const Icon(Icons.arrow_forward_rounded, color: DcdcTheme.accent, size: 24),
            const SizedBox(width: 24),

            // 中：电路拓扑示意
            Expanded(
              child: sel == null
                  ? Text(s.disNoResult, style: DcdcTheme.labelStyle)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                              s.disEqMethod(_methodLabel(s, sel.method)),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: DcdcTheme.text,
                              ),
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: DcdcTheme.signalBg,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                s.disErrLabel((sel.error * 100).toStringAsFixed(2)),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: DcdcTheme.signal,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (int i = 0; i < sel.resistors.length; i++) ...[
                              if (i > 0)
                                Text(
                                  sel.method == '并联' ? '||' : '+',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: DcdcTheme.accent,
                                  ),
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: DcdcTheme.surface,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: DcdcTheme.border),
                                ),
                                child: Text(
                                  '${_fmt(sel.resistors[i])} kΩ',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: DcdcTheme.text,
                                    fontFamily: 'SF Mono',
                                  ),
                                ),
                              ),
                            ],
                            const Text(
                              '=',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: DcdcTheme.muted),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: DcdcTheme.signalBg,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: DcdcTheme.signal.withValues(alpha: 0.5)),
                              ),
                              child: Text(
                                '${_fmt(sel.total)} kΩ',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: DcdcTheme.signal,
                                  fontFamily: 'SF Mono',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),

            if (sel != null) ...[
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: _copyCurrentRecipe,
                icon: const Icon(Icons.copy_rounded, size: 15),
                label: Text(s.disCopyBtn),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  textStyle: const TextStyle(fontSize: 13),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 目标阻值预设胶囊：DCDC 衍生 RT 测试序列 v2（分层精选）。
  ///
  /// 全量序列 = DCDC 计算环节中 RB 仅使用 {10k, 22k, 47k, 100k} 时，
  /// 22 个 Vout × 17 个真实芯片 VFB 场景的目标 RT = K × RB
  /// → 971 个唯一值（详见 docs/DCDC衍生RT测试序列.md 与 tests/dcdc_derived_rt.json）。
  /// 可拆解域内（RT≤1000kΩ）在 E6+E24@1% 下 100% 有解；
  /// 此处按 K 四段精选 14 个（含主流场景与挑战值），覆盖小 K 到大 K 全区间。
  static const List<({double val, String scene})> _rtTestSequence = [
    // 小 K (<1)：低压内核 / Vout 接近 VFB
    (val: 2.2, scene: '1.1@1.0·22k'),
    (val: 5.0, scene: '0.9@0.6·10k'),
    (val: 11.0, scene: '0.9@0.6·22k'),
    // 中低 K (1~3)
    (val: 12.5, scene: '1.8@0.8·10k'),
    (val: 22.0, scene: '1.0@0.5·22k'),
    (val: 31.25, scene: '3.3@0.8·10k'),
    // 中高 K (3~8)
    (val: 44.0, scene: '1.8@0.6·22k'),
    (val: 56.0, scene: '3.3@0.5·10k'),
    (val: 68.75, scene: '3.3@0.8·22k'),
    (val: 99.0, scene: '3.3@0.6·22k'),
    // 大 K (≥8)：高压差 / 工业母线
    (val: 146.875, scene: '3.3@0.8·47k'),
    (val: 240.0, scene: '15@0.6·10k'),
    (val: 312.5, scene: '3.3@0.8·100k'),
    (val: 733.333, scene: '5.0@0.6·100k'),
  ];

  Widget _targetPresets() {
    // 预设胶囊需要全精度（如 146.875k 不能被 _fmt 的紧凑规则截成 146.9k），
    // 否则点击后写入的目标值会偏离真实 DCDC 衍生 RT。
    String prec(double v) {
      var s = v.toStringAsFixed(6);
      s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
      return s;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _rtTestSequence.map((item) {
            final isSelected = double.tryParse(_targetCtrl.text.trim()) == item.val;
            return InkWell(
              onTap: () {
                _targetCtrl.text = prec(item.val);
                _disassemble();
              },
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isSelected ? DcdcTheme.accentDim : DcdcTheme.panel,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isSelected ? DcdcTheme.accent : DcdcTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${prec(item.val)}k',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                        color: isSelected ? DcdcTheme.accent : DcdcTheme.text,
                      ),
                    ),
                    Text(
                      item.scene,
                      style: TextStyle(
                        fontSize: 10,
                        fontFamily: 'SF Mono',
                        color: isSelected ? DcdcTheme.accent.withValues(alpha: 0.8) : DcdcTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 4),
        Text(
          '测试序列 v2：全量 971 值见 docs/DCDC衍生RT测试序列.md（可拆域内 E6+E24@1% 覆盖率 100%）',
          style: DcdcTheme.labelStyle,
        ),
      ],
    );
  }

  Widget _precisionButtons() {
    const values = ['0.5', '1', '2', '5'];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: values.map((v) {
        final isSelected = _precisionCtrl.text.trim() == v;
        return InkWell(
          onTap: () {
            _precisionCtrl.text = v;
            _disassemble();
          },
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isSelected ? DcdcTheme.accentDim : DcdcTheme.panel,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: isSelected ? DcdcTheme.accent : DcdcTheme.border),
            ),
            child: Text(
              '$v%',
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

  Widget _seriesTile(String label, bool value, ValueChanged<bool?> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: Checkbox(
              value: value,
              onChanged: onChanged,
              activeColor: DcdcTheme.accent,
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: DcdcTheme.valueStyle,
              maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  Widget _radio(String label, bool value) {
    final selected = _costFirst == value;
    return InkWell(
      onTap: () {
        setState(() => _costFirst = value);
        _disassemble();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 16,
              color: selected ? DcdcTheme.accent : DcdcTheme.muted,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: DcdcTheme.valueStyle)),
          ],
        ),
      ),
    );
  }
}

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
            child: Text(text, style: const TextStyle(fontSize: 12, height: 1.4, color: DcdcTheme.muted)),
          ),
        ],
      );
}
