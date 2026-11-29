/// 移动端专用电路示意图（响应式，横竖屏自适应）
///
/// 与桌面 CustomPainter 固定坐标画法不同，这里完全用 Flutter 弹性布局组件
/// （Row/Column/Expanded/FittedBox）搭建，横屏 800×360dp 与竖屏 393×873dp
/// 都不会乱：竖屏纵向堆叠、横屏自动压缩，电阻框随可用宽度收缩。
/// 分压拓扑：VIN/VOUT 顶轨 → R上 → 采样节点 → R下 → GND，
/// 变量命名按场景（DCDC: RT/RB/FB；K比例: R1/R2/抽头）。
library;

import 'package:flutter/material.dart';
import '../theme.dart';

/// 响应式分压电路示意图。
class MobileDividerDiagram extends StatelessWidget {
  final String topLabel;      // 顶轨名称，如 "VOUT 3.273V" / "VIN 12V"
  final String topResistor;   // 上臂名称，如 "RT" / "R1"
  final String topValue;      // 上臂阻值，如 "68 kΩ"
  final String tapLabel;      // 采样点名称，如 "FB 0.8V" / "ADC 采样脚"
  final String bottomResistor;// 下臂名称，如 "RB" / "R2"
  final String bottomValue;   // 下臂阻值
  final String formula;       // 底部公式，如 "Vout = VFB × (1 + RT/RB)"
  final String? composition;  // 上臂构成说明，如 "RT 由 68 单颗实现"
  final bool compact;

  const MobileDividerDiagram({
    super.key,
    required this.topLabel,
    required this.topResistor,
    required this.topValue,
    required this.tapLabel,
    required this.bottomResistor,
    required this.bottomValue,
    required this.formula,
    this.composition,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final compact = this.compact;
    // 纯内容示意图，不带自身容器/底色/边框——外层 _MCard 统一提供容器，
    // 避免「卡片套卡片」的视觉错乱（桌面端 CircuitDiagram 同理是透明画布）。
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 顶轨
        _rail(topLabel, DcdcTheme.text),
        _wire(compact ? 10 : 16),
        // 上臂电阻
        _resistor(topResistor, topValue),
        _wire(compact ? 10 : 16),
        // 采样节点 + 右侧引线标签
        _tapNode(compact),
        _wire(compact ? 10 : 16),
        // 下臂电阻
        _resistor(bottomResistor, bottomValue),
        _wire(compact ? 8 : 12),
        // 地
        _ground(),
        if (composition != null) ...[
              const SizedBox(height: 6),
              Text(composition!,
                  style: const TextStyle(fontSize: 10, color: DcdcTheme.muted),
                  textAlign: TextAlign.center),
            ],
            const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(formula,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: DcdcTheme.accent,
                    fontFamily: 'SF Mono'),
                textAlign: TextAlign.center),
          ),
      ],
    );
  }

  Widget _rail(String label, Color color) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                color: color, fontFamily: 'SF Mono')),
      );

  Widget _wire(double h) => Container(
        width: 2, height: h, color: DcdcTheme.wire,
      );

  /// 竖向长方形电阻符号：高 > 宽的竖放长条，上下短引线，
  /// 名称与阻值并排标在矩形右侧。
  /// 左占位 = (可用宽 − 矩形宽) / 2，让矩形本体严格居中、对齐上下引线；
  /// 标签向右排，用 Flexible 防止极端长阻值溢出。
  Widget _resistor(String name, String value) => LayoutBuilder(
        builder: (context, c) {
          const bodyW = 22.0;
          const gap = 10.0;
          final leftPad = (c.maxWidth - bodyW) / 2;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(width: leftPad),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 2, height: 10, color: DcdcTheme.wire),
                  Container(
                    width: bodyW,
                    height: 48,
                    decoration: BoxDecoration(
                      color: DcdcTheme.panelHi,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: DcdcTheme.wire, width: 1.5),
                    ),
                  ),
                  Container(width: 2, height: 10, color: DcdcTheme.wire),
                ],
              ),
              const SizedBox(width: gap),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name,
                        style: const TextStyle(fontSize: 12,
                            fontWeight: FontWeight.w700, color: DcdcTheme.text)),
                    Text(value,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: DcdcTheme.accent,
                            fontFamily: 'SF Mono')),
                  ],
                ),
              ),
            ],
          );
        },
      );

  Widget _tapNode(bool compact) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 左侧节点圆点 + 竖线
          Container(
            width: 10, height: 10,
            decoration: const BoxDecoration(
                color: DcdcTheme.signal, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('◄ $tapLabel',
                  style: const TextStyle(fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: DcdcTheme.signal,
                      fontFamily: 'SF Mono')),
            ),
          ),
        ],
      );

  Widget _ground() => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 28, height: 2, color: DcdcTheme.wire),
          Container(width: 18, height: 2, color: DcdcTheme.wire),
          Container(width: 8, height: 2, color: DcdcTheme.wire),
          const SizedBox(height: 2),
          const Text('GND',
              style: TextStyle(fontSize: 10, color: DcdcTheme.muted)),
        ],
      );
}

/// 响应式"串并联贴片构成"示意图（拆解页用）。
/// [parts] 为参与组合的阻值，[method] 为 串联/并联/单颗。
class MobileCombineDiagram extends StatelessWidget {
  final List<String> parts;
  final String method;
  final String result;
  const MobileCombineDiagram({
    super.key,
    required this.parts,
    required this.method,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final isParallel = method == '并联';
    final symbol = isParallel ? '‖' : '+';
    // 纯内容构成图，不带自身容器——外层结果条目统一提供底色/边框，
    // 避免嵌套卡片的视觉错乱。每颗电阻用竖向长方形符号（高 > 宽）+ 上下短引线，
    // 阻值标在矩形下方。串联用竖线相连、并联用 ‖ 并排。
    Widget resBox(String v) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 2, height: 6, color: DcdcTheme.wire),
            Container(
              width: 18,
              height: 32,
              decoration: BoxDecoration(
                color: DcdcTheme.panelHi,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(color: DcdcTheme.wire, width: 1.5),
              ),
            ),
            Container(width: 2, height: 6, color: DcdcTheme.wire),
            const SizedBox(height: 2),
            Text('$v kΩ',
                style: const TextStyle(fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: DcdcTheme.text,
                    fontFamily: 'SF Mono')),
          ],
        );
    Widget connector() => Container(
          margin: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          height: 44,
          child: Text(symbol,
              style: const TextStyle(fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: DcdcTheme.accent)),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int i = 0; i < parts.length; i++) ...[
              if (i > 0) connector(),
              resBox(parts[i]),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text('=',
                  style: TextStyle(fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: DcdcTheme.muted)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: DcdcTheme.signalBg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: DcdcTheme.signal.withValues(alpha: 0.5)),
              ),
              child: Text(result,
                  style: const TextStyle(fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: DcdcTheme.signal,
                      fontFamily: 'SF Mono')),
            ),
          ],
        ),
      ),
    );
  }
}
