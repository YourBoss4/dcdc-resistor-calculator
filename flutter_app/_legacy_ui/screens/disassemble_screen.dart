/// 元器件拆解 Tab UI（1:1 复刻 V4_mobile 网页版）
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../logic/disassemble_calc.dart';
import '../logic/series.dart';
import '../logic/dcdc_calc.dart' show formatResistance;
import '../theme.dart';

class DisassembleScreen extends StatefulWidget {
  const DisassembleScreen({super.key});

  @override
  State<DisassembleScreen> createState() => _DisassembleScreenState();
}

class _DisassembleScreenState extends State<DisassembleScreen> {
  // 输入（默认 10 kΩ 1% → E6 必出结果 6.8+3.3=10.1，便于演示）
  final _targetCtrl = TextEditingController(text: '10');
  final _tolCtrl = TextEditingController(text: '1');
  final _customCtrl = TextEditingController();

  // 系列多选（默认 E6 + 自定义开启，与 V4 一致）
  bool _useE6 = true;
  bool _useE12 = false;
  bool _useE24 = false;
  bool _useE96 = false;
  bool _useCustom = true;

  // 结果
  List<DisassembleResult> _results = [];

  @override
  void dispose() {
    _targetCtrl.dispose();
    _tolCtrl.dispose();
    _customCtrl.dispose();
    super.dispose();
  }

  void _setTol(String v) => setState(() => _tolCtrl.text = v);

  void _calculate() {
    final target = double.tryParse(_targetCtrl.text);
    final tolPct = double.tryParse(_tolCtrl.text);
    if (target == null || target <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效的目标电阻值（> 0）')),
      );
      return;
    }
    final precision = (tolPct ?? 1) / 100.0;

    List<double>? custom;
    if (_useCustom && _customCtrl.text.trim().isNotEmpty) {
      custom = _customCtrl.text
          .split(',')
          .map((s) => double.tryParse(s.trim()))
          .where((r) => r != null && r > 0)
          .cast<double>()
          .toList();
    }

    setState(() {
      _results = disassembleResistorCalc(
        target: target,
        precision: precision,
        e6: _useE6,
        e12: _useE12,
        e24: _useE24,
        e96: _useE96,
        custom: custom,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ───── 拆解参数卡 ─────
          _SectionCard(
            title: '拆解参数设置',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InfoBox(
                  title: '功能说明',
                  body: '将非标准电阻值拆解为标准电阻的串联或并联组合。'
                      '适用于需要特定阻值但库存中没有的情况，或用于 BOM 成本优化。',
                ),
                const SizedBox(height: 12),
                _NumField(label: '目标电阻值 (kΩ)', controller: _targetCtrl),
                const SizedBox(height: 12),
                _NumField(label: '允许误差 (%)', controller: _tolCtrl),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    _Chip(label: '0.1%', onTap: () => _setTol('0.1')),
                    _Chip(label: '1%', onTap: () => _setTol('1')),
                    _Chip(label: '2%', onTap: () => _setTol('2')),
                    _Chip(label: '5%', onTap: () => _setTol('5')),
                  ],
                ),
                const SizedBox(height: 12),
                _NumField(
                  label: '自定义电阻 (可选, 逗号分隔, 单位 kΩ)',
                  controller: _customCtrl,
                  hint: '如：10, 47, 100, 220',
                  required: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ───── 电阻系列多选 ─────
          _SectionCard(
            title: '启用的电阻系列',
            child: Column(
              children: [
                _CheckTile(
                  label: 'E6 系列 [1.0, 1.5, 2.2, 3.3, 4.7, 6.8]',
                  value: _useE6,
                  onChanged: (v) => setState(() => _useE6 = v ?? false),
                ),
                _CheckTile(
                  label: 'E12 系列',
                  value: _useE12,
                  onChanged: (v) => setState(() => _useE12 = v ?? false),
                ),
                _CheckTile(
                  label: 'E24 系列',
                  value: _useE24,
                  onChanged: (v) => setState(() => _useE24 = v ?? false),
                ),
                _CheckTile(
                  label: 'E96 系列',
                  value: _useE96,
                  onChanged: (v) => setState(() => _useE96 = v ?? false),
                ),
                _CheckTile(
                  label: '自定义电阻',
                  value: _useCustom,
                  onChanged: (v) => setState(() => _useCustom = v ?? false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ───── 按钮组 ─────
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _calculate,
                  icon: const Icon(Icons.calculate_outlined),
                  label: const Text('开始拆解计算'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () => setState(() => _results = []),
                child: const Text('清空'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ───── 结果卡 ─────
          _SectionCard(
            title: '拆解结果',
            trailing: Text(
              '${_results.length} 组方案',
              style: const TextStyle(color: DcdcTheme.muted, fontSize: 12),
            ),
            child: _results.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      '点击「开始拆解计算」查看方案',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: DcdcTheme.muted),
                    ),
                  )
                : Column(
                    children: List.generate(_results.length, (i) {
                      final r = _results[i];
                      return _DisResultTile(key: ValueKey('dis-result-$i'), result: r);
                    }),
                  ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────── 复用的小组件 ─────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;
  const _SectionCard({required this.title, required this.child, this.trailing});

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
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                      color: DcdcTheme.accent,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    )),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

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
            if (!required)
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Text('(选填)',
                    style: TextStyle(fontSize: 11, color: DcdcTheme.muted)),
              ),
          ],
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,4}')),
          ],
          decoration: InputDecoration(hintText: hint),
          style: const TextStyle(fontSize: 15),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: onTap,
      backgroundColor: const Color(0xFFEEF0FF),
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _CheckTile extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool?> onChanged;
  const _CheckTile({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 22, height: 22,
              child: Checkbox(
                value: value,
                onChanged: onChanged,
                activeColor: DcdcTheme.accent,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String title;
  final String body;
  const _InfoBox({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0FF),
        borderRadius: BorderRadius.circular(DcdcTheme.radiusSm),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: DcdcTheme.accent,
              )),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 13, color: DcdcTheme.text, height: 1.5)),
        ],
      ),
    );
  }
}

class _DisResultTile extends StatelessWidget {
  final DisassembleResult result;
  const _DisResultTile({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final errPct = result.error * 100;
    final errorColor = errPct < 0.1
        ? DcdcTheme.ok
        : (errPct < 1 ? DcdcTheme.accent : Colors.amber.shade700);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FB),
        borderRadius: BorderRadius.circular(DcdcTheme.radiusSm),
        border: Border.all(color: DcdcTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${result.method} = ${formatResistance(result.total)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              Text(
                '±${errPct.toStringAsFixed(2)}%',
                style: TextStyle(
                  color: errorColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            result.resistors.map((r) => formatResistance(r)).join(' + '),
            style: const TextStyle(fontSize: 12, color: DcdcTheme.muted),
          ),
        ],
      ),
    );
  }
}