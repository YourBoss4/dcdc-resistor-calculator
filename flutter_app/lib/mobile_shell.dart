/// DCDC 电阻设计器 · 手机专用适配层
///
/// 设计原则：桌面双栏布局（固定侧栏 210dp + 页内固定面板 340dp）在手机上会被裁切。
/// 本文件提供单列卡片式移动界面：顶部紧凑标题栏 + 可滚动内容 + 底部导航，
/// 按屏幕宽度（< 600dp）自动切换，桌面/macOS 端保持原有 DesktopShell 不变。
/// 新手无需说明书：每个控件都自带中文标签与工程白话说明。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/dcdc_core.dart';
import '../logic/disassemble_core.dart';
import '../logic/k_advanced.dart';
import '../theme.dart';
import '../widgets/mobile_diagram.dart';

class MobileShell extends StatefulWidget {
  const MobileShell({super.key});
  @override
  State<MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends State<MobileShell> {
  int _index = 0;
  static const _nav = [
    (Icons.tune_rounded, '分压'),
    (Icons.call_split_rounded, '拆解'),
    (Icons.percent_rounded, 'K比例'),
    (Icons.help_outline_rounded, '说明'),
  ];

  @override
  Widget build(BuildContext context) {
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: DcdcTheme.surface,
        indicatorColor: DcdcTheme.accentDim,
        destinations: [
          for (final n in _nav)
            NavigationDestination(icon: Icon(n.$1), label: n.$2),
        ],
      ),
    );
  }
}

/// 手机端通用：顶部紧凑标题条
class _MHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const _MHeader(this.title, this.subtitle);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Row(
          children: [
            Container(width: 8, height: 8,
                decoration: const BoxDecoration(
                    color: DcdcTheme.signal, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DCDC DESIGNER',
                      style: const TextStyle(fontSize: 11,
                          fontWeight: FontWeight.w800, color: DcdcTheme.accent,
                          letterSpacing: 0.6)),
                  Text(title,
                      style: const TextStyle(fontSize: 18,
                          fontWeight: FontWeight.w800, color: DcdcTheme.text)),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 11, color: DcdcTheme.muted)),
                ],
              ),
            ),
          ],
        ),
      );
}

/// 手机端通用：分区卡片
class _MCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _MCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: DcdcTheme.panel,
          borderRadius: BorderRadius.circular(DcdcTheme.radius),
          border: Border.all(color: DcdcTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Container(width: 3, height: 14,
                  decoration: BoxDecoration(color: DcdcTheme.accent,
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 8),
              Expanded(child: Text(title,
                  style: const TextStyle(fontSize: 14,
                      fontWeight: FontWeight.w700, color: DcdcTheme.text))),
            ]),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      );
}

class _MChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _MChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? DcdcTheme.accentDim : DcdcTheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: selected ? DcdcTheme.accent : DcdcTheme.border),
          ),
          child: Text(label,
              style: TextStyle(fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? DcdcTheme.accent : DcdcTheme.text)),
        ),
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _calc());
  }

  @override
  void dispose() {
    _vout.dispose();
    _vfb.dispose();
    _tol.dispose();
    super.dispose();
  }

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _calc());
  }

  @override
  void dispose() {
    _target.dispose();
    _tol.dispose();
    super.dispose();
  }

  void _calc() {
    final t = double.tryParse(_target.text.trim());
    final p = double.tryParse(_tol.text.trim()) ?? 1;
    if (t == null || t <= 0) return;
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

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          const _MHeader('元器件拆解', '目标阻值买不到单颗？拆成串并联贴片组合'),
          _MCard(title: '① 目标阻值与精度', children: [
            TextField(controller: _target, inputFormatters: _numberInput,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: DcdcTheme.valueStyle,
                decoration: const InputDecoration(labelText: '目标阻值 RT (kΩ)'),
                onSubmitted: (_) => _calc()),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final v in [12.5, 31.25, 68.75, 146.875, 312.5])
                _MChip(label: '${_fmt(v)}k',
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
              _MChip(label: 'E6 大宗料', selected: _e6,
                  onTap: () { setState(() => _e6 = !_e6); _calc(); }),
              _MChip(label: 'E24 精密料', selected: _e24,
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
          _MCard(title: '② 全部拆解配方（误差升序）', children: [
            if (_disWarn != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_disWarn!,
                    style: const TextStyle(fontSize: 11, color: DcdcTheme.warn)),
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _calc());
  }

  @override
  void dispose() {
    _k.dispose();
    _tol.dispose();
    super.dispose();
  }

  void _calc() {
    final k = double.tryParse(_k.text.trim());
    final p = double.tryParse(_tol.text.trim()) ?? 1;
    if (k == null || k <= 0) return;
    try {
      setState(() => _results =
          findKRatioResistors(k, precision: p / 100));
    } catch (_) {
      setState(() => _results = []);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          const _MHeader('K 比例设计', '给定 R1÷R2 比例，反推标准电阻对'),
          _MCard(title: '① 目标比例（DCDC / ADC / EN 通用）', children: [
            TextField(controller: _k, inputFormatters: _numberInput,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: DcdcTheme.valueStyle,
                decoration: const InputDecoration(labelText: '分压比 k = R1 ÷ R2'),
                onSubmitted: (_) => _calc()),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final v in [0.25, 0.5, 1.0, 2.0, 3.0, 4.5, 8.0])
                _MChip(label: '$v',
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
          _MCard(title: '② 可用电阻对（R1 上偏置 / R2 下偏置）', children: [
            if (_results.isNotEmpty) ...[
              MobileDividerDiagram(
                topLabel: '输入端 · 目标比例 k=${_k.text.trim()}',
                topResistor: 'R1',
                topValue: '${_fmt(_results.first.r1)} kΩ',
                tapLabel: '分压抽头 k=${_results.first.kActual.toStringAsFixed(3)}',
                bottomResistor: 'R2',
                bottomValue: '${_fmt(_results.first.r2)} kΩ',
                formula: 'R1 / R2 = k  →  V采样 = Vin × R2/(R1+R2)',
              ),
              const Divider(color: DcdcTheme.border, height: 16),
            ],

            if (_results.isEmpty)
              const Text('暂无匹配，可放宽容差',
                  style: TextStyle(fontSize: 12, color: DcdcTheme.muted)),
            for (final r in _results.take(40))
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
