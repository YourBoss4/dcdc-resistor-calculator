/// DCDC 电阻设计器 · 桌面端页面
/// 深色精密仪器风：左参数面板 / 右电路图 + 白话配方 + 联动结果列表。
/// 专为新手设计：零说明书上手、所见即所得、真一键复制、点击联动。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n_x.dart';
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
    final s = context.l10n;
    final vout = double.tryParse(_voutCtrl.text.trim());
    final vfb = double.tryParse(_vfbCtrl.text.trim());

    setState(() {
      _validationWarning = null;
    });

    if (vout == null || vfb == null || vout <= 0 || vfb <= 0) {
      setState(() {
        _validationWarning = s.dcdcErrInvalid;
      });
      return;
    }
    if (vfb >= vout) {
      setState(() {
        _validationWarning = s.dcdcErrBuck(vout.toString(), vfb.toString());
      });
      return;
    }
    final tol = double.tryParse(_tolCtrl.text.trim()) ?? 3;
    if (tol < 0 || !tol.isFinite) {
      setState(() {
        _validationWarning = s.dcdcErrTol;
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
          _validationWarning = s.dcdcErrEmpty(tol.toString());
        } else if (truncated) {
          _validationWarning = s.dcdcErrTruncated('$maxResults');
        }
      });
    } catch (e) {
      _snack(s.dcdcErrCalc('$e'));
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


  /// 当前选中方案卡（窄列布局，适配画板 15% 宽定位）
  Widget _buildRecipeCard(DcdcResult sel) {
    final s = context.l10n;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: DcdcTheme.panel,
          borderRadius: BorderRadius.circular(DcdcTheme.radius),
          border: Border.all(color: DcdcTheme.accent.withValues(alpha: 0.4)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 标题：指示灯 + 方案号（方式徽章挤到第二行省略）
              Row(children: [
                const PilotLamp(color: DcdcTheme.signal, size: 7),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(s.dcdcSelectedTitle('${_selectedIndex + 1}'),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                          color: DcdcTheme.accent),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ]),
              const SizedBox(height: 6),
              _kv('VOUT', '${sel.actualVout.toStringAsFixed(4)} V', DcdcTheme.text),
              _kv('RT', '${_fmt(sel.rt)} kΩ', DcdcTheme.accent),
              _kv('RB', '${_fmt(sel.rb)} kΩ', DcdcTheme.accent),
              _kv(s.dcdcColParts, sel.resistors.map(_fmt).join(sel.method == '并联' ? '‖' : '+'), DcdcTheme.text),
              _kv('K', (sel.rt / sel.rb).toStringAsFixed(3), DcdcTheme.muted),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: DcdcTheme.errorBg(sel.errorPercent),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                      color: DcdcTheme.errorColor(sel.errorPercent).withValues(alpha: 0.5)),
                ),
                child: Text(
                  '${sel.errorPercent >= 0 ? '+' : ''}${sel.errorPercent.toStringAsFixed(2)}%',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
                      color: DcdcTheme.errorColor(sel.errorPercent), fontFamily: 'SF Mono'),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 6),
              ElevatedButton.icon(
                onPressed: _copyCurrentRecipe,
                icon: const Icon(Icons.copy_rounded, size: 13),
                label: Text(s.dcdcCopyRecipeBtn, style: const TextStyle(fontSize: 11)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  minimumSize: const Size(0, 0),
                  textStyle: const TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      );
  }

  /// 紧凑 KV 读数行（label 左、value 右，等宽数值）
  Widget _kv(String label, String value, Color valueColor) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Text(label,
                  style: const TextStyle(fontSize: 12, color: DcdcTheme.muted)),
            ),
            Expanded(
              child: Text(value,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: valueColor,
                      fontFamily: 'SF Mono',
                      letterSpacing: 0.3)),
            ),
          ],
        ),
      );

  /// 复制当前选中的具体方案配方（真实写入剪贴板）
  void _copyCurrentRecipe() {
    final s = context.l10n;
    if (_results.isEmpty) {
      _snack(s.dcdcNoCopy);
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

    final methodZh = sel.method == '并联' ? s.methodParallel : s.methodSeries;
    final text = StringBuffer()
      ..writeln(s.dcdcTmplRecipeTitle)
      ..writeln(s.dcdcTmplTarget(_voutCtrl.text, _vfbCtrl.text))
      ..writeln(s.dcdcTmplK(
          targetK != null ? targetK.toStringAsFixed(4) : '--',
          (sel.rt / sel.rb).toStringAsFixed(4)))
      ..writeln(s.dcdcTmplRt(_fmt(sel.rt), methodZh, partsStr))
      ..writeln(s.dcdcTmplRb(_fmt(sel.rb)))
      ..writeln(s.dcdcTmplVout(sel.actualVout.toStringAsFixed(4)))
      ..writeln(s.dcdcTmplErr(
          '${sel.errorPercent >= 0 ? '+' : ''}${sel.errorPercent.toStringAsFixed(3)}',
          sel.errorMv.toStringAsFixed(1)))
      ..writeln(s.dcdcTmplIdiv(idiv));

    Clipboard.setData(ClipboardData(text: text.toString()));
    _snack(s.dcdcCopiedCurrent, isSuccess: true);
  }

  /// 批量导出全部计算结果为标准文本（真实写入剪贴板）
  void _exportAll() {
    final s = context.l10n;
    if (_results.isEmpty) {
      _snack(s.dcdcNoExport);
      return;
    }
    final lines = _results.asMap().entries.map((e) {
      final i = e.key + 1;
      final r = e.value;
      final parts = r.resistors.map(_fmt).join(r.method == '并联' ? '||' : '+');
      final idiv = _calcCurrent(r.actualVout, r.rt, r.rb);
      final method = r.method == '并联' ? s.methodParallel : s.methodSeries;
      return s.dcdcRowSummary('$i', r.actualVout.toStringAsFixed(4), _fmt(r.rt), parts,
          _fmt(r.rb), '${r.errorPercent >= 0 ? '+' : ''}${r.errorPercent.toStringAsFixed(2)}',
          idiv, method);
    }).toList();

    final text = '${s.dcdcTmplSummaryTitle}\n'
        '${s.dcdcTmplSummaryInput(_voutCtrl.text, _vfbCtrl.text, _tolCtrl.text)}\n'
        '${s.dcdcTmplSummaryTotal('${_results.length}')}\n'
        '${s.dcdcTmplDash}\n'
        '${lines.join('\n')}';

    Clipboard.setData(ClipboardData(text: text));
    _snack(s.dcdcCopiedAll('${_results.length}'), isSuccess: true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final selectedResult = _results.isEmpty
        ? null
        : _results[_selectedIndex.clamp(0, _results.length - 1)];
    final vfbValue = selectedResult == null
        ? null
        : double.tryParse(_vfbCtrl.text.trim());

    return LayoutBuilder(builder: (context, box) {
      final W = box.maxWidth, H = box.maxHeight;
      // 百分比定位：坐标来自用户画板（相对 DcdcPage 区域）
      Widget at(double l, double t, double w, double h, Widget child) => Positioned(
            left: W * l,
            top: H * t,
            width: W * w,
            height: H * h,
            child: ClipRect(child: child),
          );

      final voutBox = CardBox(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: _voutCtrl, inputFormatters: numberInput,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: DcdcTheme.valueStyle,
              decoration: InputDecoration(labelText: s.dcdcVoutLabel, isDense: true),
              onSubmitted: (_) => _calculate()),
          const SizedBox(height: 6),
          _voutPresets(),
        ]),
      );
      final vfbBox = CardBox(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: _vfbCtrl, inputFormatters: numberInput,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: DcdcTheme.valueStyle,
              decoration: InputDecoration(labelText: s.dcdcVfbLabel, isDense: true),
              onSubmitted: (_) => _calculate()),
          const SizedBox(height: 6),
          _vfbPresets(),
        ]),
      );
      final recipeBox = selectedResult == null
          ? const SizedBox.shrink()
          : _buildRecipeCard(selectedResult);
      final diagramBox = selectedResult == null
          ? const SizedBox.shrink()
          : Container(
              decoration: BoxDecoration(
                color: DcdcTheme.panel,
                borderRadius: BorderRadius.circular(DcdcTheme.radius),
                border: Border.all(color: DcdcTheme.border),
              ),
              child: SingleChildScrollView(
                child: CircuitDiagram(
                  rt: selectedResult.rt,
                  rb: selectedResult.rb,
                  vout: selectedResult.actualVout,
                  vfb: vfbValue,
                  method: selectedResult.method,
                  rtParts: selectedResult.resistors,
                  rtMethod: selectedResult.method,
                ),
              ),
            );
      final tolBox = CardBox(
        padding: const EdgeInsets.all(8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: _tolCtrl, inputFormatters: numberInput,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: DcdcTheme.valueStyle,
              decoration: InputDecoration(labelText: s.dcdcTolLabel, isDense: true),
              onSubmitted: (_) => _calculate()),
          const SizedBox(height: 4),
          Wrap(spacing: 3, children: [
            _tolChip('0.5%'), _tolChip('1%'), _tolChip('3%'),
          ]),
        ]),
      );
      final calcBox = Center(
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
              onPressed: _calculate,
              icon: const Icon(Icons.calculate_outlined, size: 18),
              label: Text(s.dcdcCalcBtn)),
        ),
      );
      final tunerBox = CardBox(
        padding: const EdgeInsets.all(10),
        child: VintageRadioTuner(
          selectedRb: _fixedRb,
          onRbChanged: (rb) { setState(() => _fixedRb = rb); _calculate(); },
          isLowK: (() {
            final vo = double.tryParse(_voutCtrl.text.trim());
            final vf = double.tryParse(_vfbCtrl.text.trim());
            return vo != null && vf != null && vf > 0 && vo > vf && (vo / vf - 1.0) < 1.0;
          })(),
        ),
      );
      // 工程推导卡（小 Vout 场景显示 K<1 提示）
      final deriveBox = _kDerivationCard();
      final resultBox = Container(
        decoration: BoxDecoration(
          color: DcdcTheme.panel,
          borderRadius: BorderRadius.circular(DcdcTheme.radius),
          border: Border.all(color: DcdcTheme.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
            child: Row(children: [
              Expanded(child: Text(s.dcdcResultCount('${_results.length}'),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                      color: DcdcTheme.muted))),
              OutlinedButton.icon(
                onPressed: _exportAll,
                icon: const Icon(Icons.ios_share_outlined, size: 14),
                label: Text(s.dcdcExportAllBtn, style: const TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 0),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
              ),
            ]),
          ),
          Expanded(
            child: _results.isEmpty
                ? Center(child: Text(s.dcdcNoMatch, style: const TextStyle(color: DcdcTheme.muted)))
                : ResultTable(
                    headers: s.dcdcHeaders.split('|'),
                    selectedIndex: _selectedIndex,
                    onRowSelected: (idx) => setState(() => _selectedIndex = idx),
                    rows: [
                      for (int i = 0; i < _results.length; i++)
                        () {
                          final r = _results[i];
                          return [
                            '${i + 1}',
                            _fmt(r.rt),
                            _fmt(r.rb),
                            r.actualVout.toStringAsFixed(4),
                            r.errorMv.toStringAsFixed(1),
                            '${r.errorPercent >= 0 ? '+' : ''}${r.errorPercent.toStringAsFixed(3)}%',
                            _calcCurrent(r.actualVout, r.rt, r.rb),
                            r.method == '并联' ? s.methodParallel : s.methodSeries,
                            r.resistors.map(_fmt).join(r.method == '并联' ? '||' : '+'),
                          ];
                        }(),
                    ],
                    errorColumn: 5,
                    sortKeys: [
                      for (final r in _results)
                        [null, r.rt, r.rb, r.actualVout, r.errorMv, r.errorPercent,
                         _currentUa(r.actualVout, r.rt, r.rb), null, null],
                    ],
                    rowErrorKinds: [
                      for (final r in _results)
                        r.errorMv.abs() < 1e-3 ? 'zero' : (r.errorMv > 0 ? 'pos' : 'neg'),
                    ],
                    rowErrorPercents: [for (final r in _results) r.errorPercent],
                  ),
          ),
        ]),
      );

      return Stack(children: [
        // 行2：Vout / VFB / 当前方案 / 电路示意图
        at(0, 0.02, 0.238, 0.30, voutBox),
        at(0.243, 0.02, 0.237, 0.30, vfbBox),
        at(0.507, 0.02, 0.153, 0.30, recipeBox),
        at(0.671, 0.02, 0.321, 0.30, diagramBox),
        // 行3：容差 / 开始计算 / 结果表（跨行3-4）
        at(0.011, 0.34, 0.231, 0.18, tolBox),
        at(0.257, 0.34, 0.222, 0.18, calcBox),
        at(0.508, 0.34, 0.476, 0.56, resultBox),
        // 行4：RB 调谐器（左）
        at(0.007, 0.55, 0.486, 0.30, tunerBox),
        at(0.01, 0.86, 0.48, 0.08, _PurposeNote(Icons.tune, s.dcdcPurpose)),
        at(0.50, 0.55, 0.22, 0.22, deriveBox),
        // 防呆提示浮层
        if (_validationWarning != null)
          at(0.02, 0.88, 0.48, 0.10,
            Container(padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: DcdcTheme.warnBg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: DcdcTheme.warn.withValues(alpha: 0.5))),
              child: Text(_validationWarning!, style: const TextStyle(fontSize: 11, color: DcdcTheme.warn)))),
      ]);
    });
  }

  /// Vout 常用电压胶囊（带小白场景说明）
  Widget _voutPresets() {
    final s = context.l10n;
    final presets = [
      (3.3, s.dcdcPresetCommon),
      (5.0, s.dcdcPresetUsb),
      (1.8, s.dcdcPresetLowPower),
      (1.2, s.dcdcPresetCore),
      (1.0, '1.0V'),
      (0.9, '0.9V'),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: presets.map((p) {
        final isSelected = double.tryParse(_voutCtrl.text.trim()) == p.$1;
        return VintageKey(
          label: p.$2,
          selected: isSelected,
          onTap: () => _selectPresetVout(p.$1),
        );
      }).toList(),
    );
  }

  /// VFB 真实芯片基准胶囊（带原厂代表芯片标注）
  Widget _vfbPresets() {
    final s = context.l10n;
    final presets = [
      (0.6, s.dcdcPresetMps),
      (0.8, s.dcdcPresetClassic),
      (0.808, s.dcdcPresetMp1584),
      (1.23, s.dcdcPresetLm2596),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: presets.map((p) {
        final isSelected = double.tryParse(_vfbCtrl.text.trim()) == p.$1;
        return VintageKey(
          label: p.$2,
          selected: isSelected,
          onTap: () => _selectPresetVfb(p.$1),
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
    final s = context.l10n;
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
              Flexible(child: Text(
                s.dcdcKDeriveTitle(_fmt(k)),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: DcdcTheme.accent,
                ),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              )),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            fixedRb != null
                ? s.dcdcKDeriveFixed(_fmt(fixedRb), _fmt(targetRt!))
                : s.dcdcKDeriveHint,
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
