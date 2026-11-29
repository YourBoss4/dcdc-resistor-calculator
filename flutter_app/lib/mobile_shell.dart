/// DCDC 电阻设计器 · 手机专用适配层
///
/// 设计原则：桌面双栏布局（固定侧栏 210dp + 页内固定面板 340dp）在手机上会被裁切。
/// 本文件提供单列卡片式移动界面：顶部紧凑标题栏 + 可滚动内容 + 底部导航，
/// 按屏幕宽度（< 600dp）自动切换，桌面/macOS 端保持原有 DesktopShell 不变。
/// 新手无需说明书：每个控件都自带中文标签与工程白话说明。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/dcdc_core.dart';
import '../logic/disassemble_core.dart';
import '../logic/k_advanced.dart';
import '../theme.dart';
import '../widgets/mobile_diagram.dart';
import '../widgets/radio_panel.dart';

/// 移动端输入持久化：SharedPreferences 薄封装，键统一 `mobile.<page>.<field>`。
/// 只存最近一次有效输入，启动时恢复；读写失败静默，不影响主流程。
class _InputStore {
  static const _p = 'mobile';
  static Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  static Future<Map<String, String>> loadStrings(String page, List<String> keys) async {
    try {
      final p = await _prefs;
      return {for (final k in keys) k: p.getString('$_p.$page.$k') ?? ''};
    } catch (_) {
      return {for (final k in keys) k: ''};
    }
  }

  /// 返回 null 表示该键从未存储过，调用方应保持代码默认值
  static Future<Map<String, bool?>> loadBools(String page, List<String> keys) async {
    try {
      final p = await _prefs;
      return {for (final k in keys) k: p.getBool('$_p.$page.$k')};
    } catch (_) {
      return {for (final k in keys) k: null};
    }
  }

  static Future<Map<String, double?>> loadDoubles(String page, List<String> keys) async {
    try {
      final p = await _prefs;
      return {for (final k in keys) k: p.getDouble('$_p.$page.$k')};
    } catch (_) {
      return {for (final k in keys) k: null};
    }
  }

  static Future<void> save(String page, Map<String, Object> values) async {
    try {
      final p = await _prefs;
      for (final e in values.entries) {
        final key = '$_p.$page.${e.key}';
        final v = e.value;
        if (v is String) {
          await p.setString(key, v);
        } else if (v is bool) {
          await p.setBool(key, v);
        } else if (v is double) {
          await p.setDouble(key, v);
        }
      }
    } catch (_) {/* 持久化失败不影响计算 */}
  }
}

class MobileShell extends StatefulWidget {
  const MobileShell({super.key});
  @override
  State<MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends State<MobileShell> {
  int _index = 0;
  // 每页对应复古模块色（与桌面侧栏一致）
  static const _nav = [
    (Icons.tune_rounded, '分压', DcdcTheme.accent),
    (Icons.call_split_rounded, '拆解', DcdcTheme.green),
    (Icons.percent_rounded, 'K比例', DcdcTheme.brown),
    (Icons.help_outline_rounded, '说明', DcdcTheme.chrome),
  ];

  @override
  Widget build(BuildContext context) {
    final landscape = MediaQuery.of(context).size.width > MediaQuery.of(context).size.height;
    return Scaffold(
      backgroundColor: DcdcTheme.canvas,
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            _MobileDcdcPage(),
            _MobileDisassemblePage(),
            _MobileKPage(),
            const _MobileHelpPage(),
          ],
        ),
      ),
      // 底部导航：木壳 + 每项指示灯，选中亮
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2E2216), Color(0xFF1A120A)],
          ),
          border: Border(top: BorderSide(color: Color(0xFF3A2E22))),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          backgroundColor: Colors.transparent,
          indicatorColor: _nav[_index].$3.withValues(alpha: 0.18),
          // 横屏矮屏压缩导航高度，给内容让出空间
          height: landscape ? 48 : 68,
          labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontSize: landscape ? 10 : 12,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
              color: s.contains(WidgetState.selected) ? _nav[_index].$3 : DcdcTheme.muted)),
          destinations: [
            for (int i = 0; i < _nav.length; i++)
              NavigationDestination(
                icon: IconTheme(
                  data: IconThemeData(
                      size: landscape ? 20 : 24, color: i == _index ? _nav[i].$3 : DcdcTheme.muted),
                  child: Icon(_nav[i].$1),
                ),
                selectedIcon: IconTheme(
                  data: IconThemeData(size: landscape ? 20 : 24, color: _nav[i].$3),
                  child: Icon(_nav[i].$1),
                ),
                label: _nav[i].$2,
              ),
          ],
        ),
      ),
    );
  }
}

/// 手机端通用：顶部紧凑标题条（指示灯 + 品牌 + 标题）
class _MHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color color;
  const _MHeader(this.title, this.subtitle, {this.color = DcdcTheme.accent});

  @override
  Widget build(BuildContext context) {
    final landscape = MediaQuery.of(context).size.width > MediaQuery.of(context).size.height;
    return Padding(
        padding: EdgeInsets.fromLTRB(16, landscape ? 6 : 14, 16, landscape ? 4 : 10),
        child: Row(
          children: [
            PilotLamp(color: color, size: landscape ? 7 : 10),
            const SizedBox(width: 8),
            Expanded(
              child: landscape
                  // 横屏矮屏：品牌+标题+副标题压成一行，节省纵向空间
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text('DCDC DESIGNER',
                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800,
                                color: color, letterSpacing: 0.4)),
                        const SizedBox(width: 10),
                        Text(title,
                            style: const TextStyle(fontSize: 15,
                                fontWeight: FontWeight.w800, color: DcdcTheme.text)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(subtitle,
                              style: const TextStyle(fontSize: 10, color: DcdcTheme.muted),
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('DCDC DESIGNER',
                            style: TextStyle(fontSize: 11,
                                fontWeight: FontWeight.w800, color: color,
                                letterSpacing: 0.6)),
                        Text(title,
                            style: const TextStyle(fontSize: 20,
                                fontWeight: FontWeight.w800, color: DcdcTheme.text)),
                        Text(subtitle,
                            style: const TextStyle(fontSize: 12, color: DcdcTheme.muted)),
                      ],
                    ),
            ),
          ],
        ),
      );
  }
}

/// 手机端通用：分区卡片（木壳包金属面板 + 金属铭牌标题）
class _MCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Color accentColor;
  const _MCard({required this.title, required this.children,
      this.accentColor = DcdcTheme.accent});

  @override
  Widget build(BuildContext context) {
    final landscape = MediaQuery.of(context).size.width > MediaQuery.of(context).size.height;
    return Container(
        margin: EdgeInsets.fromLTRB(12, 0, 12, landscape ? 8 : 12),
        padding: const EdgeInsets.all(2.5), // 木壳厚度
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A2A1A), Color(0xFF2A1E12), Color(0xFF1A120A)],
          ),
          borderRadius: BorderRadius.circular(DcdcTheme.radius + 2),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), offset: Offset(0, 3), blurRadius: 6),
          ],
        ),
        child: Container(
          padding: EdgeInsets.all(landscape ? 9 : 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF241E17), DcdcTheme.panel, Color(0xFF1A1510)],
              stops: [0.0, 0.3, 1.0],
            ),
            borderRadius: BorderRadius.circular(DcdcTheme.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 金属铭牌标题
              Container(
                padding: EdgeInsets.fromLTRB(10, landscape ? 4 : 6, 10, landscape ? 4 : 6),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [DcdcTheme.dialBg, Color(0xFFD9C99A)],
                  ),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFF6B5A3A)),
                ),
                child: Row(children: [
                  Container(width: 4, height: 13,
                      decoration: BoxDecoration(color: accentColor,
                          borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 8),
                  Expanded(child: Text(title,
                      style: const TextStyle(fontSize: 13,
                          fontWeight: FontWeight.w800, color: DcdcTheme.dialInk,
                          letterSpacing: 0.4))),
                ]),
              ),
              SizedBox(height: landscape ? 8 : 12),
              ...children,
            ],
          ),
        ),
      );
  }
}

class _MChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color accentColor;
  const _MChip({required this.label, required this.selected, required this.onTap,
      this.accentColor = DcdcTheme.accent});

  @override
  Widget build(BuildContext context) => VintageKey(
        label: label,
        selected: selected,
        onTap: onTap,
        accentColor: accentColor,
      );
}

Color _errorColor(double err) => DcdcTheme.errorColor(err);

String _fmt(double v) {
  final s = v.abs() >= 100
      ? v.toStringAsFixed(1)
      : (v.abs() >= 10 ? v.toStringAsFixed(2) : v.toStringAsFixed(3));
  return s.contains('.')
      ? s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '')
      : s;
}

final _numberInput = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
];

// ══════════════════════════ 手机端 DCDC 分压 ══════════════════════════
class _MobileDcdcPage extends StatefulWidget {
  @override
  State<_MobileDcdcPage> createState() => _MobileDcdcPageState();
}

class _MobileDcdcPageState extends State<_MobileDcdcPage> {
  final _vout = TextEditingController(text: '3.3');
  final _vfb = TextEditingController(text: '0.8');
  final _tol = TextEditingController(text: '3');
  double? _fixedRb;
  List<DcdcResult> _results = [];
  int _sel = 0;
  String? _warn;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  /// 启动时恢复上次输入，再触发首次计算
  Future<void> _restore() async {
    final s = await _InputStore.loadStrings('dcdc', ['vout', 'vfb', 'tol']);
    final b = await _InputStore.loadBools('dcdc', ['hasRb']);
    final rb = await _InputStore.loadDoubles('dcdc', ['rb']);
    if (!mounted) return;
    setState(() {
      if (s['vout']!.isNotEmpty) _vout.text = s['vout']!;
      if (s['vfb']!.isNotEmpty) _vfb.text = s['vfb']!;
      if (s['tol']!.isNotEmpty) _tol.text = s['tol']!;
      // hasRb 为 null/false 都视为未固定 RB
      _fixedRb = (b['hasRb'] ?? false) ? rb['rb'] : null;
    });
    _calc();
  }

  @override
  void dispose() {
    _vout.dispose();
    _vfb.dispose();
    _tol.dispose();
    super.dispose();
  }

  void _persist() => _InputStore.save('dcdc', {
        'vout': _vout.text.trim(),
        'vfb': _vfb.text.trim(),
        'tol': _tol.text.trim(),
        'hasRb': _fixedRb != null,
        'rb': _fixedRb ?? 0.0,
      });

  void _calc() {
    final vo = double.tryParse(_vout.text.trim());
    final vf = double.tryParse(_vfb.text.trim());
    final tol = double.tryParse(_tol.text.trim()) ?? 3;
    setState(() => _warn = null);
    if (vo == null || vf == null || vo <= 0 || vf <= 0) {
      setState(() => _warn = '请填写有效的输出电压与基准电压（均需大于 0）');
      return;
    }
    if (vf >= vo) {
      setState(() => _warn = '输出电压必须大于芯片基准 VFB（降压电路特性）');
      return;
    }
    if (tol < 0 || !tol.isFinite) {
      setState(() => _warn = '容差需为不小于 0 的数字');
      return;
    }
    _persist();
    try {
      var r = calculateDcdcResistors(
        vout: vo, vfb: vf, tolerance: tol,
        customRb: _fixedRb == null ? null : [_fixedRb!],
        preferParallel: true,
      );
      // 与桌面端/小程序同口径：结果 >300 条时封顶，避免全量渲染卡顿
      const maxResults = 300;
      final truncated = r.length > maxResults;
      if (truncated) r = r.sublist(0, maxResults);
      setState(() {
        _results = r;
        _sel = 0;
        if (r.isEmpty) {
          _warn = '当前条件下未找到合适组合，可放宽容差或切换 RB 档位';
        } else if (truncated) {
          _warn = '匹配方案超过 $maxResults 组，仅展示排序最前的 $maxResults 组（收紧容差可减少结果）';
        }
      });
    } catch (e) {
      setState(() => _warn = '计算出错：$e');
    }
  }

  /// 分压回路电流（与桌面端同口径）
  static String _idiv(double vout, double rt, double rb) {
    final rTotalK = rt + rb;
    if (rTotalK <= 0) return '--';
    final uA = (vout / rTotalK) * 1000;
    return uA >= 1000 ? '${(uA / 1000).toStringAsFixed(2)} mA' : '${uA.toStringAsFixed(1)} μA';
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
  }

  /// 复制当前选中方案配方（与桌面端文本格式一致，可直接贴进原理图/BOM）
  void _copyCurrent() {
    if (_results.isEmpty) return;
    final sel = _results[_sel.clamp(0, _results.length - 1)];
    final partsStr = sel.resistors.map(_fmt).join(sel.method == '并联' ? ' || ' : ' + ');
    final voutVal = double.tryParse(_vout.text.trim());
    final vfbVal = double.tryParse(_vfb.text.trim());
    final targetK = (voutVal != null && vfbVal != null && vfbVal > 0 && voutVal > vfbVal)
        ? voutVal / vfbVal - 1.0 : null;
    final text = StringBuffer()
      ..writeln('【DCDC 分压电阻配方】')
      ..writeln('• 目标电压: ${_vout.text} V (芯片基准 VFB: ${_vfb.text} V)')
      ..writeln('• 分压比 K (RT/RB): 目标 ${targetK != null ? targetK.toStringAsFixed(4) : '--'} | 实际 ${(sel.rt / sel.rb).toStringAsFixed(4)}')
      ..writeln('• 上偏置 RT: ${_fmt(sel.rt)} kΩ  [${sel.method}: $partsStr kΩ]')
      ..writeln('• 下偏置 RB: ${_fmt(sel.rb)} kΩ  [单颗标准料]')
      ..writeln('• 实际输出: ${sel.actualVout.toStringAsFixed(4)} V')
      ..writeln('• 输出误差: ${sel.errorPercent >= 0 ? '+' : ''}${sel.errorPercent.toStringAsFixed(3)}% (${sel.errorMv.toStringAsFixed(1)} mV)')
      ..writeln('• 分压回路电流: ${_idiv(sel.actualVout, sel.rt, sel.rb)}');
    Clipboard.setData(ClipboardData(text: text.toString()));
    _snack('✓ 已复制当前方案配方');
  }

  /// 复制全部方案（每行一条，便于批量贴进 BOM）
  void _copyAll() {
    if (_results.isEmpty) return;
    final lines = _results.asMap().entries.map((e) {
      final r = e.value;
      final parts = r.resistors.map(_fmt).join(r.method == '并联' ? '||' : '+');
      return '#${e.key + 1} | Vout=${r.actualVout.toStringAsFixed(4)}V | RT=${_fmt(r.rt)}k ($parts) | RB=${_fmt(r.rb)}k | 误差=${r.errorPercent >= 0 ? '+' : ''}${r.errorPercent.toStringAsFixed(2)}% | ${r.method}';
    }).toList();
    Clipboard.setData(ClipboardData(text:
        '【DCDC 分压计算结果汇总】\n输入目标: Vout=${_vout.text}V, VFB=${_vfb.text}V, 容差=${_tol.text}%\n方案总计: ${_results.length} 组\n${'-' * 56}\n${lines.join('\n')}'));
    _snack('✓ 已复制全部 ${_results.length} 组结果');
  }

  /// 移动端统一的两枚复制按钮行
  Widget _copyRow({required VoidCallback onCurrent, required VoidCallback onAll}) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(children: [
          Expanded(
            child: OutlinedButton.icon(
                onPressed: onCurrent,
                icon: const Icon(Icons.content_copy, size: 15),
                label: const Text('复制当前', style: TextStyle(fontSize: 12))),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
                onPressed: onAll,
                icon: const Icon(Icons.playlist_add_check, size: 15),
                label: const Text('复制全部', style: TextStyle(fontSize: 12))),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isLandscapePhone = mq.size.width > mq.size.height;
    final cur = _results.isEmpty
        ? null
        : _results[_sel.clamp(0, _results.length - 1)];
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        const _MHeader('分压电阻计算', '输入目标电压，自动求解 RT / RB 贴片配方'),
        _MCard(title: '① 目标电压（芯片手册可查 VFB）', children: [
          TextField(controller: _vout, inputFormatters: _numberInput,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: DcdcTheme.valueStyle,
              decoration: const InputDecoration(labelText: '目标输出电压 Vout (V)'),
              onSubmitted: (_) => _calc()),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final v in [1.0, 1.2, 1.8, 3.3, 5.0])
              _MChip(label: '${v}V', selected: double.tryParse(_vout.text.trim()) == v,
                  onTap: () { _vout.text = '$v'; _calc(); }),
          ]),
          const SizedBox(height: 14),
          TextField(controller: _vfb, inputFormatters: _numberInput,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: DcdcTheme.valueStyle,
              decoration: const InputDecoration(labelText: '芯片反馈基准 VFB (V)'),
              onSubmitted: (_) => _calc()),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final v in [0.6, 0.8, 0.808, 1.23])
              _MChip(label: '${v}V', selected: double.tryParse(_vfb.text.trim()) == v,
                  onTap: () { _vfb.text = '$v'; _calc(); }),
          ]),
        ]),
        _MCard(title: '② 下偏置 RB 档位（现成阻值，可选）', children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final rb in <double?>[null, 4.7, 10, 22, 47, 100])
              _MChip(label: rb == null ? '自动推荐' : '${_fmt(rb)}k',
                  selected: _fixedRb == rb,
                  onTap: () { setState(() => _fixedRb = rb); _calc(); }),
          ]),
          const SizedBox(height: 10),
          TextField(controller: _tol, inputFormatters: _numberInput,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: DcdcTheme.valueStyle,
              decoration: const InputDecoration(labelText: '允许误差容差 (%)'),
              onSubmitted: (_) => _calc()),
        ]),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SizedBox(width: double.infinity,
              child: ElevatedButton.icon(
                  onPressed: _calc,
                  icon: const Icon(Icons.calculate_outlined),
                  label: const Text('开始计算'))),
        ),
        if (_warn != null)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: DcdcTheme.warnBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: DcdcTheme.warn.withValues(alpha: 0.5))),
            child: Row(children: [
              const Icon(Icons.info_outline, size: 16, color: DcdcTheme.warn),
              const SizedBox(width: 8),
              Expanded(child: Text(_warn!,
                  style: const TextStyle(fontSize: 12, color: DcdcTheme.warn))),
            ]),
          ),
        if (cur != null) ...[
          const SizedBox(height: 12),
          _MCard(title: '③ 贴装指导（当前选中方案）', children: [
            MobileDividerDiagram(
              topLabel: 'VOUT ${cur.actualVout.toStringAsFixed(3)} V',
              topResistor: 'RT',
              topValue: '${_fmt(cur.rt)} kΩ',
              tapLabel: '${_vfb.text.trim()}V 采样节点',
              bottomResistor: 'RB',
              bottomValue: '${_fmt(cur.rb)} kΩ',
              formula: 'Vout = VFB × (1 + RT/RB)',
              composition: 'RT 由 ${cur.resistors.map(_fmt).join(cur.method == '并联' ? '‖' : '+')} ${cur.method}实现',
              compact: isLandscapePhone,
            ),
            const Divider(color: DcdcTheme.border, height: 16),
            Text('RT 贴 ${_fmt(cur.rt)} kΩ（${cur.resistors.map(_fmt).join(cur.method == '并联' ? ' ‖ ' : ' + ')} ${cur.method}）',
                style: DcdcTheme.valueStyle),
            const SizedBox(height: 4),
            Text('RB 贴 ${_fmt(cur.rb)} kΩ  →  实际输出 ${cur.actualVout.toStringAsFixed(4)} V',
                style: const TextStyle(fontSize: 12, color: DcdcTheme.muted)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: _errorColor(cur.errorPercent).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6)),
              child: Text(
                '误差 ${cur.errorPercent >= 0 ? '+' : ''}${cur.errorPercent.toStringAsFixed(3)}% · 分压比 K=${(cur.rt / cur.rb).toStringAsFixed(3)}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                    color: _errorColor(cur.errorPercent))),
            ),
            _copyRow(onCurrent: _copyCurrent, onAll: _copyAll),
          ]),
          _MCard(title: '④ 全部方案（点选切换上方指导）', children: [
            for (int i = 0; i < _results.length; i++)
              _resultTile(i, _results[i]),
          ]),
        ],
      ],
    );
  }

  Widget _resultTile(int i, DcdcResult r) {
    final sel = _sel == i;
    return InkWell(
      onTap: () => setState(() => _sel = i),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: sel ? DcdcTheme.accentDim : DcdcTheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: sel ? DcdcTheme.accent : DcdcTheme.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text('#${i + 1}  RT ${_fmt(r.rt)}k / RB ${_fmt(r.rb)}k',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                      color: sel ? DcdcTheme.accent : DcdcTheme.text)),
            ),
            const SizedBox(width: 8),
            Text('${r.errorPercent >= 0 ? '+' : ''}${r.errorPercent.toStringAsFixed(2)}%',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                    color: _errorColor(r.errorPercent))),
          ]),
          const SizedBox(height: 3),
          Text('${r.resistors.map(_fmt).join(r.method == '并联' ? ' ‖ ' : ' + ')}  ${r.method} · ${r.actualVout.toStringAsFixed(3)}V',
              style: const TextStyle(fontSize: 11, color: DcdcTheme.muted)),
        ]),
      ),
    );
  }
}

// ══════════════════════════ 手机端 元器件拆解 ══════════════════════════
class _MobileDisassemblePage extends StatefulWidget {
  @override
  State<_MobileDisassemblePage> createState() => _MobileDisassemblePageState();
}

class _MobileDisassemblePageState extends State<_MobileDisassemblePage> {
  final _target = TextEditingController(text: '68.75');
  final _tol = TextEditingController(text: '1');
  bool _e6 = true, _e24 = true;
  List<DisassembleResult> _results = [];
  String? _disWarn;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final s = await _InputStore.loadStrings('dis', ['target', 'tol']);
    final b = await _InputStore.loadBools('dis', ['e6', 'e24']);
    if (!mounted) return;
    setState(() {
      if (s['target']!.isNotEmpty) _target.text = s['target']!;
      if (s['tol']!.isNotEmpty) _tol.text = s['tol']!;
      // null = 从未存储，保持默认 E6/E24 双开
      if (b['e6'] != null) _e6 = b['e6']!;
      if (b['e24'] != null) _e24 = b['e24']!;
    });
    _calc();
  }

  @override
  void dispose() {
    _target.dispose();
    _tol.dispose();
    super.dispose();
  }

  void _persist() => _InputStore.save('dis', {
        'target': _target.text.trim(),
        'tol': _tol.text.trim(),
        'e6': _e6,
        'e24': _e24,
      });

  void _calc() {
    final t = double.tryParse(_target.text.trim());
    final p = double.tryParse(_tol.text.trim()) ?? 1;
    if (t == null || t <= 0) return;
    _persist();
    try {
      var r = disassembleResistor(t, p / 100, e6: _e6, e24: _e24);
      // 与桌面端同口径：结果 >300 条时封顶，避免全量渲染卡顿
      const maxResults = 300;
      final truncated = r.length > maxResults;
      if (truncated) r = r.sublist(0, maxResults);
      setState(() {
        _results = r;
        _disWarn = truncated ? '匹配配方超过 $maxResults 组，仅展示误差最小的前 $maxResults 组' : null;
      });
    } catch (_) {
      setState(() {
        _results = [];
        _disWarn = null;
      });
    }
  }

  /// 复制全部拆解配方（与桌面端文本格式一致）
  void _copyAll() {
    if (_results.isEmpty) return;
    final lines = _results.asMap().entries.map((e) {
      final r = e.value;
      final parts = r.resistors.map(_fmt).join(r.method == '并联' ? '||' : '+');
      return '#${e.key + 1} | $parts (${r.method}) | 总计=${_fmt(r.total)}kΩ | 误差=${(r.error * 100).toStringAsFixed(3)}%';
    }).toList();
    Clipboard.setData(ClipboardData(text:
        '【目标阻值 ${_target.text}kΩ 拆解结果汇总 (共 ${_results.length} 组)】\n${lines.join('\n')}'));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text('✓ 已复制全部 ${_results.length} 组拆解配方'),
          duration: const Duration(seconds: 2)));
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          const _MHeader('元器件拆解', '目标阻值买不到单颗？拆成串并联贴片组合', color: DcdcTheme.green),
          _MCard(title: '① 目标阻值与精度', accentColor: DcdcTheme.green, children: [
            TextField(controller: _target, inputFormatters: _numberInput,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: DcdcTheme.valueStyle,
                decoration: const InputDecoration(labelText: '目标阻值 RT (kΩ)'),
                onSubmitted: (_) => _calc()),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final v in [12.5, 31.25, 68.75, 146.875, 312.5])
                _MChip(accentColor: DcdcTheme.green, label: '${_fmt(v)}k',
                    selected: double.tryParse(_target.text.trim()) == v,
                    onTap: () { _target.text = '$v'; _calc(); }),
            ]),
            const SizedBox(height: 12),
            TextField(controller: _tol, inputFormatters: _numberInput,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: DcdcTheme.valueStyle,
                decoration: const InputDecoration(labelText: '允许误差 (%)'),
                onSubmitted: (_) => _calc()),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              _MChip(accentColor: DcdcTheme.green, label: 'E6 大宗料', selected: _e6,
                  onTap: () { setState(() => _e6 = !_e6); _calc(); }),
              _MChip(accentColor: DcdcTheme.green, label: 'E24 精密料', selected: _e24,
                  onTap: () { setState(() => _e24 = !_e24); _calc(); }),
            ]),
          ]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(width: double.infinity,
                child: ElevatedButton.icon(
                    onPressed: _calc,
                    icon: const Icon(Icons.call_split),
                    label: const Text('开始拆解'))),
          ),
          const SizedBox(height: 12),
          _MCard(title: '② 全部拆解配方（误差升序）', accentColor: DcdcTheme.green, children: [
            if (_disWarn != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_disWarn!,
                    style: const TextStyle(fontSize: 11, color: DcdcTheme.warn)),
              ),
            if (_results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                      onPressed: _copyAll,
                      icon: const Icon(Icons.playlist_add_check, size: 15),
                      label: const Text('复制全部配方', style: TextStyle(fontSize: 12))),
                ),
              ),
            if (_results.isEmpty)
              const Text('暂无匹配组合，可勾选更多系列或放宽容差',
                  style: TextStyle(fontSize: 12, color: DcdcTheme.muted)),
            for (final r in _results) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: DcdcTheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: DcdcTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    MobileCombineDiagram(
                      parts: r.resistors.map(_fmt).toList(),
                      method: r.method,
                      result: '${_fmt(r.total)} kΩ',
                    ),
                    const SizedBox(height: 2),
                    Text('${r.method} · 误差 ${(r.error * 100).toStringAsFixed(3)}%',
                        style: TextStyle(fontSize: 11, color: _errorColor(r.error * 100))),
                  ],
                ),
              ),
            ],
          ]),
        ],
      );
}

// ══════════════════════════ 手机端 K 比例 ══════════════════════════
class _MobileKPage extends StatefulWidget {
  @override
  State<_MobileKPage> createState() => _MobileKPageState();
}

class _MobileKPageState extends State<_MobileKPage> {
  final _k = TextEditingController(text: '4.5');
  final _tol = TextEditingController(text: '1');
  List<KRatioResult> _results = [];
  String? _kWarn;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final s = await _InputStore.loadStrings('kratio', ['k', 'tol']);
    if (!mounted) return;
    setState(() {
      if (s['k']!.isNotEmpty) _k.text = s['k']!;
      if (s['tol']!.isNotEmpty) _tol.text = s['tol']!;
    });
    _calc();
  }

  @override
  void dispose() {
    _k.dispose();
    _tol.dispose();
    super.dispose();
  }

  void _persist() => _InputStore.save('kratio', {
        'k': _k.text.trim(),
        'tol': _tol.text.trim(),
      });

  void _calc() {
    final k = double.tryParse(_k.text.trim());
    final p = double.tryParse(_tol.text.trim()) ?? 1;
    if (k == null || k <= 0) return;
    _persist();
    try {
      var r = findKRatioResistors(k, precision: p / 100);
      // 与分压/拆解页同口径：结果 >300 条时封顶，避免全量渲染卡顿
      const maxResults = 300;
      final truncated = r.length > maxResults;
      if (truncated) r = r.sublist(0, maxResults);
      setState(() {
        _results = r;
        _kWarn = truncated ? '匹配电阻对超过 $maxResults 组，仅展示排序最前的 $maxResults 组（收紧容差可减少结果）' : null;
      });
    } catch (_) {
      setState(() {
        _results = [];
        _kWarn = null;
      });
    }
  }

  /// 复制全部电阻对（每行一条）
  void _copyAll() {
    if (_results.isEmpty) return;
    final lines = _results.asMap().entries.map((e) {
      final r = e.value;
      return '#${e.key + 1} | R1=${_fmt(r.r1)}k | R2=${_fmt(r.r2)}k | k=${r.kActual.toStringAsFixed(4)} | 误差=${(r.error * 100).toStringAsFixed(3)}%';
    }).toList();
    Clipboard.setData(ClipboardData(text:
        '【目标比例 k=${_k.text} 电阻对汇总 (共 ${_results.length} 组)】\n${lines.join('\n')}'));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text('✓ 已复制全部 ${_results.length} 组电阻对'),
          duration: const Duration(seconds: 2)));
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          const _MHeader('K 比例设计', '给定 R1÷R2 比例，反推标准电阻对（ADC 采集 / EN 门限）', color: DcdcTheme.brown),
          _MCard(title: '① 目标比例 k = R1 ÷ R2', accentColor: DcdcTheme.brown, children: [
            TextField(controller: _k, inputFormatters: _numberInput,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: DcdcTheme.valueStyle,
                decoration: const InputDecoration(labelText: '分压比 k = R1 ÷ R2'),
                onSubmitted: (_) => _calc()),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final v in [0.25, 0.5, 1.0, 2.0, 3.0, 4.5, 8.0])
                _MChip(accentColor: DcdcTheme.brown, label: '$v',
                    selected: double.tryParse(_k.text.trim()) == v,
                    onTap: () { _k.text = '$v'; _calc(); }),
            ]),
            const SizedBox(height: 12),
            TextField(controller: _tol, inputFormatters: _numberInput,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: DcdcTheme.valueStyle,
                decoration: const InputDecoration(labelText: '允许误差 (%)'),
                onSubmitted: (_) => _calc()),
          ]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(width: double.infinity,
                child: ElevatedButton.icon(
                    onPressed: _calc,
                    icon: const Icon(Icons.calculate_outlined),
                    label: const Text('计算电阻对'))),
          ),
          const SizedBox(height: 12),
          _MCard(title: '② 可用电阻对（R1 上偏置 / R2 下偏置）', accentColor: DcdcTheme.brown, children: [
            if (_results.isNotEmpty) ...[
              MobileDividerDiagram(
                topLabel: '输入端 · 目标比例 k=${_k.text.trim()}',
                topResistor: 'R1',
                topValue: '${_fmt(_results.first.r1)} kΩ',
                tapLabel: '分压抽头 k=${_results.first.kActual.toStringAsFixed(3)}',
                bottomResistor: 'R2',
                bottomValue: '${_fmt(_results.first.r2)} kΩ',
                formula: 'k = R1 / R2  →  V采样 = Vin × 1/(1 + k)',
              ),
              const Divider(color: DcdcTheme.border, height: 16),
            ],

            if (_kWarn != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_kWarn!,
                    style: const TextStyle(fontSize: 11, color: DcdcTheme.warn)),
              ),
            if (_results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                      onPressed: _copyAll,
                      icon: const Icon(Icons.playlist_add_check, size: 15),
                      label: const Text('复制全部电阻对', style: TextStyle(fontSize: 12))),
                ),
              ),
            if (_results.isEmpty)
              const Text('暂无匹配，可放宽容差',
                  style: TextStyle(fontSize: 12, color: DcdcTheme.muted)),
            for (final r in _results)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: DcdcTheme.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: DcdcTheme.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('R1 = ${_fmt(r.r1)} kΩ   R2 = ${_fmt(r.r2)} kΩ',
                      style: DcdcTheme.valueStyle),
                  const SizedBox(height: 3),
                  Text('实际比例 ${r.kActual.toStringAsFixed(4)} · 误差 ${(r.error * 100).toStringAsFixed(3)}%',
                      style: TextStyle(fontSize: 11, color: _errorColor(r.error * 100))),
                ]),
              ),
          ]),
        ],
      );
}

// ══════════════════════════ 手机端 使用说明 ══════════════════════════
class _MobileHelpPage extends StatelessWidget {
  const _MobileHelpPage();
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const _MHeader('使用说明', '让天下没有难做的设计'),
          _MCard(title: '三步上手', children: [
            _helpRow('1', '分压', '填 Vout 与 VFB（查芯片手册），点开始计算，得到 RT / RB 贴片配方。'),
            _helpRow('2', '拆解', '目标阻值买不到单颗时，把它拆成 E6/E24 的串并联组合。'),
            _helpRow('3', 'K 比例', 'ADC 采样、芯片 EN 欠压锁定等场景只需给定 R1÷R2 比例。'),
          ]),
          _MCard(title: '误差颜色怎么看', children: [
            _legend(DcdcTheme.signal, '翡翠绿 = 零误差 / 极优，可直接抄进原理图'),
            _legend(const Color(0xFFF5A623), '暖橙到红 = 超压，输出偏高（可作 IR 压降裕量）'),
            _legend(const Color(0xFF4EA8DE), '冷蓝到深蓝 = 欠压，输出偏低（优先级最低）'),
          ]),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('纯本地运行 · 不上传数据 · 电阻单位统一为 kΩ',
                style: TextStyle(fontSize: 11, color: DcdcTheme.muted)),
          ),
        ],
      );

  Widget _helpRow(String n, String t, String d) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 24, height: 24,
              decoration: BoxDecoration(
                  color: DcdcTheme.accentDim,
                  borderRadius: BorderRadius.circular(6)),
              child: Center(child: Text(n,
                  style: const TextStyle(fontSize: 12,
                      fontWeight: FontWeight.w700, color: DcdcTheme.accent)))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t, style: const TextStyle(fontSize: 13,
                    fontWeight: FontWeight.w700, color: DcdcTheme.text)),
                const SizedBox(height: 2),
                Text(d, style: const TextStyle(fontSize: 12,
                    color: DcdcTheme.muted, height: 1.4)),
              ])),
        ]),
      );

  Widget _legend(Color c, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Container(width: 10, height: 10,
              decoration: BoxDecoration(color: c,
                  borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 8),
          Expanded(child: Text(t,
              style: const TextStyle(fontSize: 12, color: DcdcTheme.text))),
        ]),
      );
}
