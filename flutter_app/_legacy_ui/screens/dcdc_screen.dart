/// DCDC 分压计算 Tab 主界面
/// UI 结构：参数卡 → 系列选择 → 电路图 → 结果列表
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../logic/dcdc_calc.dart';
import '../theme.dart';
import '../widgets/circuit_diagram.dart';

class DcdcScreen extends StatefulWidget {
  const DcdcScreen({super.key});

  @override
  State<DcdcScreen> createState() => _DcdcScreenState();
}

class _DcdcScreenState extends State<DcdcScreen> {
  // 输入参数
  final _voutCtrl = TextEditingController(text: '3.3');
  final _vfbCtrl = TextEditingController(text: '0.8');
  final _tolCtrl = TextEditingController(text: '3');
  final _customE6Ctrl = TextEditingController();

  // 计算结果
  List<DcdcResult> _results = [];
  int? _selectedIndex;

  @override
  void dispose() {
    _voutCtrl.dispose();
    _vfbCtrl.dispose();
    _tolCtrl.dispose();
    _customE6Ctrl.dispose();
    super.dispose();
  }

  void _calculate() {
    final vout = double.tryParse(_voutCtrl.text);
    final vfb = double.tryParse(_vfbCtrl.text);
    final tol = double.tryParse(_tolCtrl.text) ?? 3;
    if (vout == null || vfb == null || vout <= 0 || vfb <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效的 Vout 和 VFB（均需 > 0）')),
      );
      return;
    }
    List<double>? customE6;
    if (_customE6Ctrl.text.trim().isNotEmpty) {
      customE6 = _customE6Ctrl.text
          .split(',')
          .map((s) => double.tryParse(s.trim()))
          .where((r) => r != null && r > 0)
          .cast<double>()
          .toList();
    }
    setState(() {
      _results = calculateDCDCResistors(
        vout: vout,
        vfb: vfb,
        tolerance: tol,
        customE6: customE6,
      );
      _selectedIndex = _results.isNotEmpty ? 0 : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ───── 参数卡 ─────
          _SectionCard(
            title: '计算参数',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _NumField(
                        label: 'Vout (V)',
                        controller: _voutCtrl,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _NumField(
                        label: 'VFB (V)',
                        controller: _vfbCtrl,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _NumField(
                  label: '容差 (%)',
                  controller: _tolCtrl,
                ),
                const SizedBox(height: 12),
                _NumField(
                  label: '自定义 E6 电阻 (kΩ, 逗号分隔)',
                  controller: _customE6Ctrl,
                  hint: '例：33, 47, 68',
                  required: false,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _calculate,
                    icon: const Icon(Icons.calculate_outlined),
                    label: const Text('计算'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ───── 电路图 ─────
          _SectionCard(
            title: '电路示意图',
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: CircuitDiagram(
                highlightRt: _selectedIndex != null
                    ? _results[_selectedIndex!].rt
                    : null,
                highlightRb: _selectedIndex != null
                    ? _results[_selectedIndex!].rb
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ───── 结果卡 ─────
          _SectionCard(
            title: '计算结果 (${_results.length} 条)',
            child: _results.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      '点击「计算」查看候选 RT/RB',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: DcdcTheme.muted),
                    ),
                  )
                : Column(
                    children: List.generate(_results.length, (i) {
                      final r = _results[i];
                      final selected = i == _selectedIndex;
                      return _ResultTile(
                        key: ValueKey('dcdc-result-$i'),
                        result: r,
                        selected: selected,
                        onTap: () => setState(() => _selectedIndex = i),
                      );
                    }),
                  ),
          ),
        ],
      ),
    );
  }
}

/// 卡片容器（圆角 + 阴影 + 标题）
class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: DcdcTheme.card,
        borderRadius: BorderRadius.circular(DcdcTheme.radius),
        boxShadow: DcdcTheme.shadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: DcdcTheme.accent,
                  fontSize: 15,
                ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// 数字输入框（含 0/负/非数字防御）
class _NumField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;
  final bool required;

  const _NumField({
    required this.label,
    required this.controller,
    this.hint,
    this.required = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: const TextStyle(fontSize: 13, color: DcdcTheme.muted)),
            if (!required) const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Text('(选填)', style: TextStyle(fontSize: 11, color: DcdcTheme.muted)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            // 允许数字 + 最多一个小数点
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,4}')),
          ],
          decoration: InputDecoration(hintText: hint),
          style: const TextStyle(fontSize: 15),
        ),
      ],
    );
  }
}

/// 单条结果
class _ResultTile extends StatelessWidget {
  final DcdcResult result;
  final bool selected;
  final VoidCallback onTap;
  const _ResultTile({
    super.key,
    required this.result,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sign = result.errorPercent >= 0 ? '+' : '';
    final errorColor = result.errorPercent.abs() < 0.5
        ? DcdcTheme.ok
        : (result.errorPercent < 0 ? Colors.amber.shade700 : DcdcTheme.bad);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(DcdcTheme.radiusSm),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? DcdcTheme.accent.withOpacity(0.08) : const Color(0xFFF7F8FB),
          borderRadius: BorderRadius.circular(DcdcTheme.radiusSm),
          border: Border.all(
            color: selected ? DcdcTheme.accent : DcdcTheme.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'RT = ${formatResistance(result.rt)}    RB = ${formatResistance(result.rb)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                Text(
                  '${sign}${result.errorPercent.toStringAsFixed(2)}%',
                  style: TextStyle(
                    color: errorColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${result.method}（${result.resistors.map((r) => formatResistance(r)).join(' + ')}）',
              style: const TextStyle(fontSize: 12, color: DcdcTheme.muted),
            ),
            const SizedBox(height: 2),
            Text(
              '实际 Vout = ${result.actualVout.toStringAsFixed(3)} V  误差 ${result.errorMv.toStringAsFixed(1)} mV',
              style: const TextStyle(fontSize: 12, color: DcdcTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}