/// K 比例设计 · 桌面端页面
/// 深色精密仪器风：左参数面板 / 右分压示意 + 白话配方 + 联动结果列表。
/// 专为新手设计：所见即所得、真一键复制、点击联动、零门槛上手。
/// 支持三大核心工程场景：DCDC反馈分压、ADC采集分压、电源芯片EN/UVLO欠压锁定。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/dcdc_core.dart' show parseCustomResistors;
import '../logic/k_advanced.dart'
    show
        KAdvancedResult,
        KRatioResult,
        ResistorWay,
        findKRatioResistors,
        solveKRatioAdvanced;
import '../l10n/l10n_x.dart';
import '../theme.dart';

class _KScenarioPreset {
  final double k;
  final String label;
  final String detail;
  const _KScenarioPreset({
    required this.k,
    required this.label,
    required this.detail,
  });
}

class _ScenarioDef {
  final String title;
  final String shortTitle;
  final IconData icon;
  final String formula;
  final String topRailName;
  final String tapName;
  final String bottomRailName;
  final String circuitFormula;
  final String Function(double k) deriveNote;
  final List<_KScenarioPreset> presets;

  const _ScenarioDef({
    required this.title,
    required this.shortTitle,
    required this.icon,
    required this.formula,
    required this.topRailName,
    required this.tapName,
    required this.bottomRailName,
    required this.circuitFormula,
    required this.deriveNote,
    required this.presets,
  });
}

class KRatioPage extends StatefulWidget {
  const KRatioPage({super.key});

  @override
  State<KRatioPage> createState() => _KRatioPageState();
}

class _KRatioPageState extends State<KRatioPage> {
  // ── 应用场景分类：0=DCDC反馈分压, 1=ADC采集分压, 2=芯片EN欠压锁定 ──
  int _scenarioCategory = 0;

  /// K 比例页定位：纯 K 值计算器（给定 k = R1/R2 反推标准电阻对），
  /// 典型应用是 ADC 分压采集与芯片 EN/UVLO 门限，不再含 DCDC 反馈场景
  /// （DCDC 分压请用「DCDC 分压」页）。
  /// 场景表按当前语言构建（文案含在闭包里，语言切换后随 build 重建）。
  List<_ScenarioDef> _scenarios(S s) => [
        _ScenarioDef(
          title: s.kSc1Title,
          shortTitle: s.kSc1Short,
          icon: Icons.analytics_outlined,
          formula: s.kSc1Formula,
          topRailName: s.kSc1Top,
          tapName: s.kSc1Tap,
          bottomRailName: s.kSc1Bottom,
          circuitFormula: s.kSc1Circuit,
          deriveNote: (k) => s.kSc1Derive(
              (12.0 / (1 + k)).toStringAsFixed(3),
              ((12.0 / (1 + k)) / 3.3 * 100).clamp(0, 100).toStringAsFixed(1)),
          presets: [
            // 3.3V 量程（STM32/ESP32/MCU 内置 ADC）
            _KScenarioPreset(k: 2.6364, label: s.kP12to33, detail: s.kP12to33D),
            _KScenarioPreset(k: 6.2727, label: s.kP24to33, detail: s.kP24to33D),
            _KScenarioPreset(k: 0.5152, label: s.kP5to33, detail: s.kP5to33D),
            _KScenarioPreset(k: 13.5455, label: s.kP48to33, detail: s.kP48to33D),
            _KScenarioPreset(k: 9.9091, label: s.kP36to33, detail: s.kP36to33D),
            _KScenarioPreset(k: 29.303, label: s.kP100to33, detail: s.kP100to33D),
            _KScenarioPreset(k: 1.2424, label: s.kP74to33, detail: s.kP74to33D),
            // 2.5V 基准（外部 VREF：REF5025 等）
            _KScenarioPreset(k: 3.8, label: s.kP12to25, detail: s.kP12to25D),
            _KScenarioPreset(k: 8.6, label: s.kP24to25, detail: s.kP24to25D),
            _KScenarioPreset(k: 1.0, label: s.kP5to25, detail: s.kP5to25D),
            // 2.048V 基准（MCP3221/ADS1115 常用）
            _KScenarioPreset(k: 4.8594, label: s.kP12to2048, detail: s.kP12to2048D),
            _KScenarioPreset(k: 10.7188, label: s.kP24to2048, detail: s.kP24to2048D),
            // 1.8V 量程（低功耗 MCU）
            _KScenarioPreset(k: 1.3333, label: s.kP42to18, detail: s.kP42to18D),
            _KScenarioPreset(k: 5.6667, label: s.kP12to18, detail: s.kP12to18D),
            _KScenarioPreset(k: 1.0556, label: s.kP37to18, detail: s.kP37to18D),
            // 3.0V 量程
            _KScenarioPreset(k: 4.0, label: s.kP15to30, detail: s.kP15to30D),
          ],
        ),
        _ScenarioDef(
          title: s.kSc2Title,
          shortTitle: s.kSc2Short,
          icon: Icons.shield_outlined,
          formula: s.kSc2Formula,
          topRailName: s.kSc2Top,
          tapName: s.kSc2Tap,
          bottomRailName: s.kSc2Bottom,
          circuitFormula: s.kSc2Circuit,
          deriveNote: (k) => s.kSc2Derive((1.2 * (1 + k)).toStringAsFixed(2)),
          presets: [
            _KScenarioPreset(k: 9.0, label: s.kPEn12, detail: s.kPEn12D),
            _KScenarioPreset(k: 6.5, label: s.kPEn9, detail: s.kPEn9D),
            _KScenarioPreset(k: 2.75, label: s.kPEn45, detail: s.kPEn45D),
            _KScenarioPreset(k: 14.0, label: s.kPEn18, detail: s.kPEn18D),
            _KScenarioPreset(k: 7.4, label: s.kPEn105, detail: s.kPEn105D),
            _KScenarioPreset(k: 6.5, label: s.kPEn6, detail: s.kPEn6D),
            _KScenarioPreset(k: 19.0, label: s.kPEn24, detail: s.kPEn24D),
          ],
        ),
      ];

  // ── 基础参数 ──
  final _kCtrl = TextEditingController(text: '2.6364');
  final _precisionCtrl = TextEditingController(text: '1');

  // ── 高级模式参数 ──
  final _userValuesCtrl = TextEditingController();
  final _forbiddenCtrl = TextEditingController();
  final _r1BoundsCtrl = TextEditingController(text: '5,1000');
  final _r2BoundsCtrl = TextEditingController(text: '4,100');

  bool _advanced = false;
  bool _useE24 = true;
  bool _useE96 = false;
  bool _useE6 = false;

  // ── 基础模式系列收紧（2026-11-20）：默认保持跨端口径 R2=E24；
  //    收紧后 R1/R2 都必须命中所选系列网格（E24/E12/E6 大宗料）。 ──
  List<({String label, String mode, String hint})> _seriesModes(S s) => [
        (label: s.kSeriesDefault, mode: 'default', hint: s.kSeriesDefaultHint),
        (label: s.kSeriesE24, mode: 'e24', hint: s.kSeriesE24Hint),
        (label: s.kSeriesE12, mode: 'e12', hint: s.kSeriesE12Hint),
        (label: s.kSeriesE6, mode: 'e6', hint: s.kSeriesE6Hint),
      ];
  String _seriesMode = 'default';

  static final Map<String, List<double>> _seriesGrids = {
    'e24': _expandSeries(const [
      1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0,
      3.3, 3.6, 3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8, 7.5, 8.2, 9.1,
    ]),
    'e12': _expandSeries(const [
      1.0, 1.2, 1.5, 1.8, 2.2, 2.7, 3.3, 3.9, 4.7, 5.6, 6.8, 8.2,
    ]),
    'e6': _expandSeries(const [1.0, 2.2, 3.3, 4.7, 6.8]),
  };

  static List<double> _expandSeries(List<double> base) {
    final s = <double>{};
    for (final b in base) {
      for (final m in [1.0, 10.0, 100.0, 1000.0]) {
        s.add((b * m * 1e6).round() / 1e6);
      }
    }
    return s.toList()..sort();
  }
  int _maxParts = 2;
  bool _r1Series = true;
  bool _r1Parallel = true;
  bool _r2Series = true;
  bool _r2Parallel = true;

  // ── 结果与选中项 ──
  List<KRatioResult> _basicResults = [];
  List<KAdvancedResult> _advancedResults = [];
  int _selectedIndex = 0;

  static const _precisionPresets = <double>[0.5, 1, 2, 5];

  final numberInput = [
    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _calculate());
  }

  @override
  void dispose() {
    _kCtrl.dispose();
    _precisionCtrl.dispose();
    _userValuesCtrl.dispose();
    _forbiddenCtrl.dispose();
    _r1BoundsCtrl.dispose();
    _r2BoundsCtrl.dispose();
    super.dispose();
  }

  static String _fmt(double v) {
    final s = v.abs() >= 100
        ? v.toStringAsFixed(1)
        : (v.abs() >= 10 ? v.toStringAsFixed(2) : v.toStringAsFixed(3));
    return s.contains('.') ? s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '') : s;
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

  String _implLabel(S s, double value, ResistorWay way) {
    if (way.method == '单颗' || way.parts.length <= 1) {
      return s.kImplSingle(_fmt(value));
    }
    final symbol = way.method == '串联' ? ' + ' : ' || ';
    final method = way.method == '串联' ? s.methodSeries : s.methodParallel;
    return s.kImplCombo(_fmt(value), way.parts.map(_fmt).join(symbol), method);
  }

  List<double>? _parseBounds(String text) {
    final parts = text.split(',').map((s) => double.tryParse(s.trim())).toList();
    if (parts.length != 2 ||
        parts[0] == null ||
        parts[1] == null ||
        parts[0]! <= 0 ||
        parts[1]! <= 0 ||
        parts[0]! > parts[1]!) {
      return null;
    }
    return [parts[0]!, parts[1]!];
  }

  void _calculate() {
    final s = context.l10n;
    final k = double.tryParse(_kCtrl.text.trim());
    final precision = double.tryParse(_precisionCtrl.text.trim());
    if (k == null || k <= 0 || !k.isFinite) {
      _snack(s.kErrInvalid);
      return;
    }
    if (precision == null || precision < 0 || precision > 100) {
      _snack(s.kErrPrec);
      return;
    }

    try {
      if (_advanced) {
        final bounds1 = _parseBounds(_r1BoundsCtrl.text.trim());
        final bounds2 = _parseBounds(_r2BoundsCtrl.text.trim());
        if (bounds1 == null || bounds2 == null) {
          _snack(s.kErrBounds);
          return;
        }
        if (!_useE24 && !_useE96 && !_useE6) {
          _snack(s.kErrNoSeries);
          return;
        }
        final userValues = parseCustomResistors(_userValuesCtrl.text);
        final forbidden = parseCustomResistors(_forbiddenCtrl.text);
        if (userValues.isEmpty && !_useE24 && !_useE96) {
          _snack(s.kErrNoUser);
          return;
        }
        final results = solveKRatioAdvanced(
          k,
          tolerance: precision / 100,
          userValues: userValues.isEmpty ? null : userValues,
          forbidden: forbidden.isEmpty ? null : forbidden,
          useE24: _useE24,
          useE96: _useE96,
          useE6: _useE6,
          r1Bounds: bounds1,
          r2Bounds: bounds2,
          maxParts: _maxParts,
          r1AllowSeries: _r1Series,
          r1AllowParallel: _r1Parallel,
          r2AllowSeries: _r2Series,
          r2AllowParallel: _r2Parallel,
        );
        setState(() {
          _advancedResults = results;
          _basicResults = const [];
          _selectedIndex = 0;
        });
      } else {
        final grid = _seriesMode == 'default' ? null : _seriesGrids[_seriesMode];
        final results = findKRatioResistors(
          k,
          precision: precision / 100,
          r2Grid: grid,
          r1Grid: grid,
        );
        setState(() {
          _basicResults = results;
          _advancedResults = const [];
          _selectedIndex = 0;
        });
      }
    } catch (e) {
      _snack(s.kErrCalc('$e'));
    }
  }

  void _switchScenario(int index) {
    if (_scenarioCategory == index) return;
    setState(() {
      _scenarioCategory = index;
      final firstPreset = _scenarios(context.l10n)[index].presets.first;
      _kCtrl.text = firstPreset.k == firstPreset.k.roundToDouble()
          ? firstPreset.k.toInt().toString()
          : firstPreset.k.toString();
    });
    _calculate();
  }

  void _copyCurrentRecipe() {
    final s = context.l10n;
    final curScenario = _scenarios(s)[_scenarioCategory];
    final text = StringBuffer();
    String errStr(double err) => '${err >= 0 ? '+' : ''}${err.toStringAsFixed(3)}';
    if (_advanced) {
      if (_advancedResults.isEmpty) {
        _snack(s.kNoCopy);
        return;
      }
      final sel = _advancedResults[_selectedIndex.clamp(0, _advancedResults.length - 1)];
      final targetK = double.tryParse(_kCtrl.text.trim()) ?? sel.kActual;
      final err = ((sel.kActual - targetK) / targetK) * 100;
      text
        ..writeln(s.kTmplTitle(curScenario.shortTitle))
        ..writeln(s.kTmplScenario(curScenario.title))
        ..writeln(s.kTmplFormula(curScenario.formula))
        ..writeln(s.kTmplTarget(_kCtrl.text))
        ..writeln(s.kTmplAssembly(
            _implLabel(s, sel.r1, sel.r1Way), _implLabel(s, sel.r2, sel.r2Way)))
        ..writeln(s.kTmplActual(sel.kActual.toStringAsFixed(4), errStr(err)))
        ..writeln(s.kTmplDerive(curScenario.deriveNote(sel.kActual)))
        ..writeln(s.kTmplParts('${sel.priority[0]}'));
    } else {
      if (_basicResults.isEmpty) {
        _snack(s.kNoCopy);
        return;
      }
      final sel = _basicResults[_selectedIndex.clamp(0, _basicResults.length - 1)];
      final err = ((sel.kActual - sel.kTarget) / sel.kTarget) * 100;
      text
        ..writeln(s.kTmplTitle(curScenario.shortTitle))
        ..writeln(s.kTmplScenario(curScenario.title))
        ..writeln(s.kTmplFormula(curScenario.formula))
        ..writeln(s.kTmplTargetApprox(_kCtrl.text, sel.kTarget.toStringAsFixed(3)))
        ..writeln(s.kTmplAssemblyBasic(_fmt(sel.r1), _fmt(sel.r2)))
        ..writeln(s.kTmplActual(sel.kActual.toStringAsFixed(4), errStr(err)))
        ..writeln(s.kTmplDerive(curScenario.deriveNote(sel.kActual)));
    }
    Clipboard.setData(ClipboardData(text: text.toString()));
    _snack(s.kCopiedCurrent, isSuccess: true);
  }

  void _exportAll() {
    final s = context.l10n;
    final count = _advanced ? _advancedResults.length : _basicResults.length;
    if (count == 0) return;
    final lines = <String>[];
    if (_advanced) {
      for (int i = 0; i < _advancedResults.length; i++) {
        final x = _advancedResults[i];
        lines.add(s.kRowAdv('${i + 1}', _implLabel(s, x.r1, x.r1Way),
            _implLabel(s, x.r2, x.r2Way), x.kActual.toStringAsFixed(4),
            (x.error * 100).toStringAsFixed(3)));
      }
    } else {
      for (int i = 0; i < _basicResults.length; i++) {
        final r = _basicResults[i];
        lines.add(s.kRowBasic('${i + 1}', _fmt(r.r1), _fmt(r.r2),
            r.kActual.toStringAsFixed(4), (r.error * 100).toStringAsFixed(3)));
      }
    }
    Clipboard.setData(ClipboardData(text: lines.join('\n')));
    _snack(s.kCopiedAll('$count'), isSuccess: true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final count = _advanced ? _advancedResults.length : _basicResults.length;
    final curScenario = _scenarios(s)[_scenarioCategory];

    double? currentR1;
    double? currentR2;
    String? currentR1Desc;
    String? currentR2Desc;
    double? currentActualK;
    double? currentErrPercent;

    final targetK = double.tryParse(_kCtrl.text.trim()) ?? 4.5;

    if (_advanced && _advancedResults.isNotEmpty) {
      final sel = _advancedResults[_selectedIndex.clamp(0, _advancedResults.length - 1)];
      currentR1 = sel.r1;
      currentR2 = sel.r2;
      currentR1Desc = _implLabel(s, sel.r1, sel.r1Way);
      currentR2Desc = _implLabel(s, sel.r2, sel.r2Way);
      currentActualK = sel.kActual;
      currentErrPercent = ((sel.kActual - targetK) / targetK) * 100;
    } else if (!_advanced && _basicResults.isNotEmpty) {
      final sel = _basicResults[_selectedIndex.clamp(0, _basicResults.length - 1)];
      currentR1 = sel.r1;
      currentR2 = sel.r2;
      currentR1Desc = '${_fmt(sel.r1)} kΩ (${s.methodSingle})';
      currentR2Desc = '${_fmt(sel.r2)} kΩ (${s.methodSingle})';
      currentActualK = sel.kActual;
      currentErrPercent = ((sel.kActual - sel.kTarget) / sel.kTarget) * 100;
    }

    return Scaffold(
      backgroundColor: DcdcTheme.canvas,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ───── 左侧：参数面板 ─────
            SizedBox(
              width: 340,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── 场景切换器（DCDC / ADC / EN） ──
                    _scenarioSelector(),
                    const SizedBox(height: 12),

                    // ── 分压比参数输入与快捷 ──
                    CardBox(accentColor: DcdcTheme.brown,
                      title: s.kParamCardTitle,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 场景公式物理说明卡
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F161E),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFF1E2B38)),
                            ),
                            child: Row(
                              children: [
                                Icon(curScenario.icon, size: 16, color: DcdcTheme.accent),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    curScenario.formula,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: DcdcTheme.accent,
                                      fontFamily: 'SF Mono',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          TextField(
                            controller: _kCtrl,
                            inputFormatters: numberInput,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: DcdcTheme.valueStyle,
                            decoration: InputDecoration(
                              labelText: s.kInputLabel,
                              hintText: s.kInputHint,
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.refresh, size: 18),
                                tooltip: s.kRefreshTip,
                                onPressed: _calculate,
                              ),
                            ),
                            onSubmitted: (_) => _calculate(),
                          ),
                          const SizedBox(height: 8),

                          // 对应场景的典型预设胶囊
                          _scenarioPresetsGrid(curScenario),
                          const SizedBox(height: 10),

                          // 通用比值胶囊行：整数 / 常用分数 / 2 的幂
                          _commonRatioChips(),
                          const SizedBox(height: 10),

                          // 系列收紧胶囊行：大宗料成本收紧
                          _seriesModeChips(),
                          const SizedBox(height: 14),

                          TextField(
                            controller: _precisionCtrl,
                            inputFormatters: numberInput,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: DcdcTheme.valueStyle,
                            decoration: InputDecoration(labelText: s.kPrecLabel),
                            onSubmitted: (_) => _calculate(),
                          ),
                          const SizedBox(height: 8),
                          _presetRow(s.kPrecQuick, _precisionPresets, _precisionCtrl),
                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.kAdvancedTitle, style: DcdcTheme.valueStyle),
                                    const SizedBox(height: 2),
                                    Text(s.kAdvancedSub, style: DcdcTheme.labelStyle),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _advanced,
                                onChanged: (v) {
                                  setState(() => _advanced = v);
                                  _calculate();
                                },
                                activeColor: DcdcTheme.accent,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // 高级模式展开项
                    if (_advanced) ...[
                      const SizedBox(height: 12),
                      CardBox(accentColor: DcdcTheme.brown,
                        title: s.kAdvCardTitle,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _userValuesCtrl,
                              style: DcdcTheme.valueStyle,
                              decoration: InputDecoration(
                                labelText: s.kUserValuesLabel,
                                hintText: s.kUserValuesHint,
                              ),
                              onSubmitted: (_) => _calculate(),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _forbiddenCtrl,
                              style: DcdcTheme.valueStyle,
                              decoration: InputDecoration(
                                labelText: s.kForbiddenLabel,
                                hintText: s.kForbiddenHint,
                              ),
                              onSubmitted: (_) => _calculate(),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _r1BoundsCtrl,
                                    style: DcdcTheme.valueStyle,
                                    decoration: InputDecoration(
                                      labelText: s.kR1BoundsLabel,
                                      hintText: '5,1000',
                                    ),
                                    onSubmitted: (_) => _calculate(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _r2BoundsCtrl,
                                    style: DcdcTheme.valueStyle,
                                    decoration: InputDecoration(
                                      labelText: s.kR2BoundsLabel,
                                      hintText: '4,100',
                                    ),
                                    onSubmitted: (_) => _calculate(),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                _check(s.kUseE24, _useE24, (v) {
                                  setState(() => _useE24 = v);
                                  _calculate();
                                }),
                                _check(s.kUseE96, _useE96, (v) {
                                  setState(() => _useE96 = v);
                                  _calculate();
                                }),
                                _check(s.kUseE6, _useE6, (v) {
                                  setState(() => _useE6 = v);
                                  _calculate();
                                }),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                _check(s.kR1Series, _r1Series, (v) {
                                  setState(() => _r1Series = v);
                                  _calculate();
                                }),
                                _check(s.kR1Parallel, _r1Parallel, (v) {
                                  setState(() => _r1Parallel = v);
                                  _calculate();
                                }),
                                _check(s.kR2Series, _r2Series, (v) {
                                  setState(() => _r2Series = v);
                                  _calculate();
                                }),
                                _check(s.kR2Parallel, _r2Parallel, (v) {
                                  setState(() => _r2Parallel = v);
                                  _calculate();
                                }),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text(s.kMaxParts, style: DcdcTheme.labelStyle),
                                const Spacer(),
                                DropdownButton<int>(
                                  value: _maxParts,
                                  dropdownColor: DcdcTheme.panel,
                                  items: [
                                    DropdownMenuItem(value: 1, child: Text(s.kParts1)),
                                    DropdownMenuItem(value: 2, child: Text(s.kParts2)),
                                    DropdownMenuItem(value: 3, child: Text(s.kParts3)),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _maxParts = v);
                                      _calculate();
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // ───── 右侧：分压示意 + 白话贴装配方 + 联动结果 ─────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 顶部电路示意
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                    child: _DividerDiagram(
                      r1: currentR1,
                      r2: currentR2,
                      k: currentActualK,
                      topRailName: curScenario.topRailName,
                      tapName: curScenario.tapName,
                      bottomRailName: curScenario.bottomRailName,
                      circuitFormula: curScenario.circuitFormula,
                    ),
                  ),

                  // 白话贴装配方卡片
                  if (currentR1 != null && currentR2 != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: DcdcTheme.panel,
                          borderRadius: BorderRadius.circular(DcdcTheme.radius),
                          border: Border.all(color: DcdcTheme.accent.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: (currentErrPercent != null
                                        ? DcdcTheme.errorColor(currentErrPercent)
                                        : DcdcTheme.signal)
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.check_circle_outline,
                                color: currentErrPercent != null
                                    ? DcdcTheme.errorColor(currentErrPercent)
                                    : DcdcTheme.signal,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        s.kSelectedTitle('${_selectedIndex + 1}'),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: DcdcTheme.accent,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (currentErrPercent != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: DcdcTheme.errorBg(currentErrPercent),
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(
                                              color: DcdcTheme.errorColor(currentErrPercent).withValues(alpha: 0.4),
                                            ),
                                          ),
                                          child: Text(
                                            s.kErrBadge('${currentErrPercent >= 0 ? '+' : ''}${currentErrPercent.toStringAsFixed(2)}'),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: DcdcTheme.errorColor(currentErrPercent),
                                              fontFamily: 'SF Mono',
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    s.kAssemblyLine(currentR1Desc!, currentR2Desc!, (currentR1 / currentR2).toStringAsFixed(4)),
                                    style: const TextStyle(fontSize: 12, color: DcdcTheme.text),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.kDeriveLine(curScenario.deriveNote(currentActualK ?? (currentR1 / currentR2))),
                                    style: const TextStyle(fontSize: 11, color: DcdcTheme.muted),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              onPressed: _copyCurrentRecipe,
                              icon: const Icon(Icons.copy_rounded, size: 15),
                              label: Text(s.dcdcCopyRecipeBtn),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                textStyle: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // 统计与导出
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                    child: Row(
                      children: [
Expanded(
                          child: Text(
                            s.kResultCount('$count'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: DcdcTheme.muted,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: count == 0 ? null : _exportAll,
                          icon: const Icon(Icons.file_download_outlined, size: 16),
                          label: Text(s.kCopyAllBtn),
                          style: TextButton.styleFrom(
                            foregroundColor: DcdcTheme.accent,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 结果表格：冷暖物理渐变色彩（绿=最优，橙红=超压，冷蓝=欠压）
                  Expanded(
                    child: count == 0
                        ? Center(
                            child: Text(
                              s.kNoMatch,
                              style: const TextStyle(color: DcdcTheme.muted),
                            ),
                          )
                        : _advanced
                            ? ResultTable(
                                headers: s.kHeadersAdv.split('|'),
                                selectedIndex: _selectedIndex,
                                onRowSelected: (i) => setState(() => _selectedIndex = i),
                                rows: [
                                  for (int i = 0; i < _advancedResults.length; i++)
                                    () {
                                      final x = _advancedResults[i];
                                      final err = ((x.kActual - targetK) / targetK) * 100;
                                      return [
                                        '${i + 1}',
                                        _implLabel(s, x.r1, x.r1Way),
                                        _implLabel(s, x.r2, x.r2Way),
                                        x.kActual.toStringAsFixed(4),
                                        '${err >= 0 ? '+' : ''}${err.toStringAsFixed(3)}%',
                                        '${x.priority[0]}',
                                      ];
                                    }(),
                                ],
                                errorColumn: 4,
                                sortKeys: [
                                  for (final x in _advancedResults)
                                    [
                                      null,                       // #
                                      null,                       // R1 组合（字符串）
                                      null,                       // R2 组合（字符串）
                                      x.kActual,                  // 实际 k
                                      ((x.kActual - targetK) / targetK) * 100, // 误差
                                      x.priority[0].toDouble(),    // 颗数
                                    ],
                                ],
                                rowErrorKinds: [
                                  for (final x in _advancedResults)
                                    ((x.kActual - targetK).abs() / targetK < 1e-4)
                                        ? 'zero'
                                        : (x.kActual > targetK ? 'pos' : 'neg'),
                                ],
                                rowErrorPercents: [
                                  for (final x in _advancedResults)
                                    ((x.kActual - targetK) / targetK) * 100,
                                ],
                              )
                            : ResultTable(
                                headers: s.kHeadersBasic.split('|'),
                                selectedIndex: _selectedIndex,
                                onRowSelected: (i) => setState(() => _selectedIndex = i),
                                rows: [
                                  for (int i = 0; i < _basicResults.length; i++)
                                    () {
                                      final r = _basicResults[i];
                                      final err = ((r.kActual - r.kTarget) / r.kTarget) * 100;
                                      return [
                                        '${i + 1}',
                                        _fmt(r.r1),
                                        _fmt(r.r2),
                                        r.kActual.toStringAsFixed(4),
                                        r.kTarget.toStringAsFixed(3),
                                        '${err >= 0 ? '+' : ''}${err.toStringAsFixed(3)}%',
                                      ];
                                    }(),
                                ],
                                errorColumn: 5,
                                sortKeys: [
                                  for (final r in _basicResults)
                                    [
                                      null,                       // #
                                      r.r1,                       // R1
                                      r.r2,                       // R2
                                      r.kActual,                  // 实际 k
                                      r.kTarget,                  // 目标档位
                                      ((r.kActual - r.kTarget) / r.kTarget) * 100, // 误差
                                    ],
                                ],
                                rowErrorKinds: [
                                  for (final r in _basicResults)
                                    ((r.kActual - r.kTarget).abs() / r.kTarget < 1e-4)
                                        ? 'zero'
                                        : (r.kActual > r.kTarget ? 'pos' : 'neg'),
                                ],
                                rowErrorPercents: [
                                  for (final r in _basicResults)
                                    ((r.kActual - r.kTarget) / r.kTarget) * 100,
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

  /// 场景选择器胶囊行
  Widget _scenarioSelector() {
    final scenarios = _scenarios(context.l10n);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF0F151C),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DcdcTheme.border),
      ),
      child: Row(
        children: List.generate(scenarios.length, (i) {
          final s = scenarios[i];
          final isSelected = _scenarioCategory == i;
          return Expanded(
            child: InkWell(
              onTap: () => _switchScenario(i),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? DcdcTheme.panelHi : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: isSelected
                      ? Border.all(color: DcdcTheme.accent, width: 1.2)
                      : null,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          s.icon,
                          size: 13,
                          color: isSelected ? DcdcTheme.accent : DcdcTheme.muted,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          s.shortTitle,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? DcdcTheme.accent : DcdcTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// 对应场景的典型预设胶囊
  Widget _scenarioPresetsGrid(_ScenarioDef scenario) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: scenario.presets.map((item) {
        final currentVal = double.tryParse(_kCtrl.text.trim());
        final isSelected = currentVal != null && (currentVal - item.k).abs() < 1e-3;
        return InkWell(
          onTap: () {
            _kCtrl.text = item.k == item.k.roundToDouble()
                ? item.k.toInt().toString()
                : item.k.toString();
            _calculate();
          },
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isSelected ? DcdcTheme.accentDim : DcdcTheme.panel,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: isSelected ? DcdcTheme.accent : DcdcTheme.border),
            ),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                    color: isSelected ? DcdcTheme.accent : DcdcTheme.text,
                  ),
                ),
                Text(
                  'k=${item.k.toStringAsFixed(item.k == item.k.roundToDouble() ? 1 : 2)}',
                  style: TextStyle(
                    fontSize: 10,
                    fontFamily: 'SF Mono',
                    color: isSelected ? DcdcTheme.accent : DcdcTheme.muted,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  /// 通用比值胶囊行：覆盖场景预设之外的常用整数比值、简单分数与 2 的幂。
  /// 用户点名：1/3、1/4、1/8、2、3、4、5、8 等"未考虑的情形"。
  static const List<({String label, double k})> _commonRatios = [
    (label: '1/8', k: 0.125),
    (label: '1/4', k: 0.25),
    (label: '1/3', k: 0.3333333),
    (label: '1/2', k: 0.5),
    (label: '2/3', k: 0.6666667),
    (label: '3/4', k: 0.75),
    (label: '1', k: 1.0),
    (label: '3/2', k: 1.5),
    (label: '2', k: 2.0),
    (label: '5/2', k: 2.5),
    (label: '3', k: 3.0),
    (label: '4', k: 4.0),
    (label: '5', k: 5.0),
    (label: '6', k: 6.0),
    (label: '8', k: 8.0),
    (label: '10', k: 10.0),
    (label: '16', k: 16.0),
    (label: '20', k: 20.0),
  ];

  Widget _commonRatioChips() {
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      children: _commonRatios.map((item) {
        final currentVal = double.tryParse(_kCtrl.text.trim());
        final isSelected = currentVal != null && (currentVal - item.k).abs() < 5e-6;
        return InkWell(
          // Key 供自动化测试精准定位（短文本如 "2"/"8" 易与结果表格撞车）
          key: ValueKey('k-ratio-${item.label}'),
          onTap: () {
            _kCtrl.text = item.k == item.k.roundToDouble()
                ? item.k.toInt().toString()
                : item.k.toString();
            _calculate();
          },
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: isSelected ? DcdcTheme.accentDim : DcdcTheme.panel,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: isSelected ? DcdcTheme.accent : DcdcTheme.border),
            ),
            child: Text(
              item.label,
              style: TextStyle(
                fontSize: 11,
                fontFamily: 'SF Mono',
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? DcdcTheme.accent : DcdcTheme.text,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// 系列收紧胶囊行：默认口径 → E24 → E12 → E6 大宗料
  Widget _seriesModeChips() {
    final modes = _seriesModes(context.l10n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: modes.map((m) {
            final isSelected = _seriesMode == m.mode;
            return InkWell(
              key: ValueKey('k-series-${m.mode}'),
              onTap: () {
                setState(() => _seriesMode = m.mode);
                _calculate();
              },
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isSelected ? DcdcTheme.accentDim : DcdcTheme.panel,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isSelected ? DcdcTheme.accent : DcdcTheme.border),
                ),
                child: Text(
                  m.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? DcdcTheme.accent : DcdcTheme.text,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 4),
        Text(
          modes.firstWhere((m) => m.mode == _seriesMode).hint,
          style: DcdcTheme.labelStyle,
        ),
      ],
    );
  }

  Widget _check(String label, bool value, ValueChanged<bool> onChanged) =>
      InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                activeColor: DcdcTheme.accent,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 4),
            Text(label, style: DcdcTheme.valueStyle),
          ],
        ),
      );

  Widget _presetRow(String label, List<double> values, TextEditingController controller) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: values.map((v) {
        final isSelected = controller.text.trim() == (v == v.roundToDouble() ? v.toInt().toString() : v.toString());
        return InkWell(
          onTap: () {
            controller.text = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
            _calculate();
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
              '${v == v.roundToDouble() ? v.toInt() : v}%',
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
}

class _DividerDiagram extends StatelessWidget {
  final double? r1;
  final double? r2;
  final double? k;
  final String topRailName;
  final String tapName;
  final String bottomRailName;
  final String circuitFormula;

  const _DividerDiagram({
    this.r1,
    this.r2,
    this.k,
    this.topRailName = 'IN',
    this.tapName = 'TAP',
    this.bottomRailName = 'GND',
    this.circuitFormula = 'k = R1 / R2',
  });

  static String _fmt(double v) => v.abs() >= 100
      ? v.toStringAsFixed(1)
      : (v.abs() >= 10 ? v.toStringAsFixed(2) : v.toStringAsFixed(3));

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 180),
        child: AspectRatio(
          aspectRatio: 400 / 250,
          child: CustomPaint(
            painter: _DividerPainter(
              r1: r1,
              r2: r2,
              k: k,
              topRailName: topRailName,
              tapName: tapName,
              bottomRailName: bottomRailName,
              circuitFormula: circuitFormula,
            ),
          ),
        ),
      );
}

class _DividerPainter extends CustomPainter {
  final double? r1;
  final double? r2;
  final double? k;
  final String topRailName;
  final String tapName;
  final String bottomRailName;
  final String circuitFormula;

  _DividerPainter({
    this.r1,
    this.r2,
    this.k,
    required this.topRailName,
    required this.tapName,
    required this.bottomRailName,
    required this.circuitFormula,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const vw = 400.0, vh = 250.0;
    final scale = size.width / vw < size.height / vh ? size.width / vw : size.height / vh;
    canvas.save();
    canvas.translate((size.width - vw * scale) / 2, (size.height - vh * scale) / 2);
    canvas.scale(scale, scale);

    final grid = Paint()
      ..color = DcdcTheme.gridLine
      ..strokeWidth = 0.6;
    for (double x = 0; x <= vw; x += 20) {
      canvas.drawLine(Offset(x, 0), Offset(x, vh), grid);
    }
    for (double y = 0; y <= vh; y += 20) {
      canvas.drawLine(Offset(0, y), Offset(vw, y), grid);
    }

    final wire = Paint()
      ..color = DcdcTheme.wire
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final node = Paint()..color = DcdcTheme.signal..style = PaintingStyle.fill;
    final fill = Paint()..color = DcdcTheme.panelHi..style = PaintingStyle.fill;

    const cx = 200.0, topY = 32.0, fbY = 125.0, gndY = 232.0;
    const railLeft = 90.0, railRight = 310.0;
    // 竖向长方形电阻符号（与分压页/移动端统一，高 > 宽）
    const boxW = 24.0, boxH = 48.0;

    canvas.drawLine(const Offset(railLeft, topY), const Offset(railRight, topY), wire);
    _text(canvas, topRailName, const Offset(cx, topY - 14), DcdcTheme.text, 13, bold: true, center: true);

    const r1Top = 56.0;
    const r1Bottom = r1Top + boxH;
    canvas.drawLine(const Offset(cx, topY), const Offset(cx, r1Top), wire);
    final r1Rect = RRect.fromRectAndRadius(Rect.fromLTWH(cx - boxW / 2, r1Top, boxW, boxH), const Radius.circular(3));
    canvas.drawRRect(r1Rect, fill);
    canvas.drawRRect(r1Rect, wire);
    _text(canvas, 'R1', const Offset(cx + boxW / 2 + 10, (r1Top + r1Bottom) / 2 - 9), DcdcTheme.text, 13, bold: true);
    _text(canvas, r1 == null ? '-- kΩ' : '${_DividerDiagram._fmt(r1!)} kΩ', const Offset(cx + boxW / 2 + 10, (r1Top + r1Bottom) / 2 + 2), DcdcTheme.accent, 12);

    canvas.drawLine(const Offset(cx, r1Bottom), const Offset(cx, fbY), wire);

    const leadRight = 290.0;
    canvas.drawLine(const Offset(cx, fbY), const Offset(leadRight, fbY), wire);
    canvas.drawLine(const Offset(leadRight, fbY - 7), const Offset(leadRight, fbY + 7), wire);
    canvas.drawCircle(const Offset(leadRight, fbY), 2.5, node);

    canvas.drawCircle(const Offset(cx, fbY), 12, Paint()..color = DcdcTheme.signal.withValues(alpha: 0.18));
    canvas.drawCircle(const Offset(cx, fbY), 4.5, node);
    _text(canvas, 'k=${k == null ? '--' : k!.toStringAsFixed(3)}', const Offset(cx - 22, fbY + 4), DcdcTheme.signal, 11, bold: true, align: TextAlign.right);
    _text(canvas, tapName, const Offset(leadRight + 8, fbY - 8), DcdcTheme.signal, 11, bold: true);

    const r2Top = fbY + 16.0;
    const r2Bottom = r2Top + boxH;
    canvas.drawLine(const Offset(cx, fbY), const Offset(cx, r2Top), wire);
    final r2Rect = RRect.fromRectAndRadius(Rect.fromLTWH(cx - boxW / 2, r2Top, boxW, boxH), const Radius.circular(3));
    canvas.drawRRect(r2Rect, fill);
    canvas.drawRRect(r2Rect, wire);
    _text(canvas, 'R2', const Offset(cx + boxW / 2 + 10, (r2Top + r2Bottom) / 2 - 9), DcdcTheme.text, 13, bold: true);
    _text(canvas, r2 == null ? '-- kΩ' : '${_DividerDiagram._fmt(r2!)} kΩ', const Offset(cx + boxW / 2 + 10, (r2Top + r2Bottom) / 2 + 2), DcdcTheme.accent, 12);

    canvas.drawLine(const Offset(cx, r2Bottom), const Offset(cx, gndY - 16), wire);
    canvas.drawLine(const Offset(cx - 18, gndY - 16), const Offset(cx + 18, gndY - 16), wire);
    canvas.drawLine(const Offset(cx - 12, gndY - 10), const Offset(cx + 12, gndY - 10), wire);
    canvas.drawLine(const Offset(cx - 6, gndY - 4), const Offset(cx + 6, gndY - 4), wire);
    _text(canvas, bottomRailName, const Offset(cx + 26, gndY - 16), DcdcTheme.muted, 11);

    _text(canvas, circuitFormula, const Offset(vw - 12, 14), DcdcTheme.muted, 11, align: TextAlign.right);
    canvas.restore();
  }

  void _text(Canvas canvas, String text, Offset offset, Color color, double size,
      {bool bold = false, bool center = false, TextAlign align = TextAlign.left}) {
    final span = TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        fontFamily: 'SF Mono',
      ),
    );
    final tp = TextPainter(text: span, textDirection: TextDirection.ltr, textAlign: align);
    tp.layout();
    var o = offset;
    if (center) {
      o = Offset(offset.dx - tp.width / 2, offset.dy - tp.height / 2);
    } else if (align == TextAlign.right) {
      o = Offset(offset.dx - tp.width, offset.dy);
    }
    tp.paint(canvas, o);
  }

  @override
  bool shouldRepaint(covariant _DividerPainter old) =>
      old.r1 != r1 ||
      old.r2 != r2 ||
      old.k != k ||
      old.topRailName != topRailName ||
      old.tapName != tapName ||
      old.bottomRailName != bottomRailName ||
      old.circuitFormula != circuitFormula;
}
